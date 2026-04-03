#include "Plugin.h"
#include "can/EquipmentDiagFile.h"
#include "can/CANFrame.h"
#include "can/CANManager.h"
#include "IEquipmentPlugin.h"
#include "architecture/PassThroughProtocolCodec.h"
#include "architecture/ITransport.h"
#include "db/EcDeviceDatabase.h"
#include <QtCore/QDir>
#include <QtCore/QCoreApplication>
#include <QtCore/QFile>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QJsonParseError>
#include <QtCore/QLoggingCategory>
#include <QtCore/QMetaObject>
#include <QtCore/QTimer>
#include <QtNetwork/QAbstractSocket>
#include <cstdint>
#include <cstring>

#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
#include "workstation/WorkstationService.h"
#include "workstation_.pb.h"
#endif

Q_LOGGING_CATEGORY(eqTel, "equipment.telemetry")

namespace Ms {

namespace {
constexpr uint32_t kMsVacuum = 0x100;
constexpr uint32_t kMsIonSource = 0x101;
constexpr uint32_t kMsCapillary = 0x102;
constexpr uint32_t kMsOpticsCollision = 0x103;
constexpr uint32_t kMsMasses = 0x104;
constexpr uint32_t kMsCeDetector = 0x105;
constexpr uint32_t kLcPump = 0x200;
constexpr uint32_t kLcOven = 0x201;
constexpr uint32_t kLcAutosampler = 0x202;
constexpr uint32_t kLcMobilePhase = 0x203;
} // namespace

EquipmentConnection::EquipmentConnection(QObject *parent)
    : QObject(parent)
{
    m_loader = new EquipmentPluginLoader(this);
    m_deviceModel = new EquipmentModuleModel(this);
    m_protocolCodec = std::make_unique<PassThroughProtocolCodec>();
    m_ecDeviceDb = std::make_unique<EcDeviceDatabase>();

    connect(m_loader, &EquipmentPluginLoader::pluginLoaded, this, [this](const QString &) {
        if (m_loader)
            m_deviceModel->setPlugins(m_loader->plugins());
    });
    connect(m_loader, &EquipmentPluginLoader::initFailed, this, [this](const QString &) {
        emit lastErrorChanged();
    });

#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    m_wsStressTimer.setSingleShot(false);
    connect(&m_wsStressTimer, &QTimer::timeout, this, [this]() {
        if (!m_workstation || !m_loader || !m_loader->transport() || !m_loader->transport()->isOpen()) {
            emit workstationTrace(tr("[stress] 已停止：传输未打开"));
            m_wsStressTimer.stop();
            return;
        }
        const QString id = m_workstation->requestVersion(5000);
        emit workstationTrace(tr("[stress] → Version id=%1").arg(id.left(8)));
        if (m_wsStressRemaining > 0) {
            --m_wsStressRemaining;
            if (m_wsStressRemaining == 0) {
                m_wsStressTimer.stop();
                emit workstationTrace(tr("[stress] 已完成设定次数"));
            }
        }
    });
#endif
}

EquipmentConnection::~EquipmentConnection()
{
    shutdown();
}

void EquipmentConnection::setShowPage(bool show)
{
    if (m_showPage == show)
        return;
    m_showPage = show;
    emit showPageChanged();
}

bool EquipmentConnection::init(const QString &configPath)
{
    return doInit(configPath);
}

bool EquipmentConnection::init(const QString &configPath, bool showPage)
{
    setShowPage(showPage);
    return doInit(configPath);
}

bool EquipmentConnection::doInit(const QString &configPath)
{
    QString path = configPath;
    if (path.isEmpty()) {
        QDir appDir(QCoreApplication::applicationDirPath());
        path = appDir.absoluteFilePath("config/equipment.json");
    }

    m_deviceModel->setCanMonitor(nullptr);
    m_deviceModel->clear();
    m_postState = QStringLiteral("idle");
    m_postReport.clear();
    m_msTelemetryValues = QJsonObject();
    m_lcTelemetryValues = QJsonObject();
    emit postStateChanged();
    emit postReportChanged();
    emit lastErrorChanged();
    emit canLiveStatusLineChanged();

    const bool dbOk = initEcDeviceDatabase();
    bool ok = dbOk && m_loader->init(path);
    if (ok) {
        qInfo() << "[equipment.telemetry] EquipmentConnection init OK, PID"
                << QCoreApplication::applicationPid() << QCoreApplication::applicationFilePath();
        equipmentDiagAppend(
            QStringLiteral("EquipmentConnection: init OK, exe %1").arg(QCoreApplication::applicationFilePath()));
        m_deviceModel->setPlugins(m_loader->plugins());
        if (auto *transport = m_loader->transport()) {
            // 不可对 lambda 使用 Qt::UniqueConnection（调试版会 qt_assert 失败）
            disconnect(transport, &ITransport::readyRead, this, &EquipmentConnection::onTransportReadyRead);
            connect(transport, &ITransport::readyRead, this, &EquipmentConnection::onTransportReadyRead,
                    Qt::UniqueConnection);
        }

        if (auto *can = m_loader->canManager()) {
            connect(can, &CANManager::connectionChanged, this, &EquipmentConnection::canConnectedChanged,
                    Qt::UniqueConnection);
            connect(can, &CANManager::trafficStatsChanged, this, &EquipmentConnection::canLiveStatusLineChanged,
                    Qt::UniqueConnection);
            connect(can, &CANManager::connectionChanged, this, &EquipmentConnection::canLiveStatusLineChanged,
                    Qt::UniqueConnection);
            connect(can, &CANManager::frameReceived, this, &EquipmentConnection::onCanFrameForTelemetry,
                    Qt::UniqueConnection);
            // 跨 DLL（equipment_can ↔ 本插件）对 CANTcpBackend 做 connect 会失败；经 CANManager 同库回调 + invokeMethod 投递
            can->setTelemetryJsonHandler([this](const QString &jsonUtf8) {
                QMetaObject::invokeMethod(this, "onTelemetryJsonString", Qt::QueuedConnection,
                                            Q_ARG(QString, jsonUtf8));
            });
            equipmentDiagAppend(QStringLiteral("OK: telemetry JSON handler via CANManager (cross-DLL safe)"));
            connect(can, &CANManager::connectionChanged, this, [this](bool) {
                emit deviceTelemetryChanged();
            });
            connect(can, &CANManager::trafficStatsChanged, this, [this] {
                emit deviceTelemetryChanged();
            });
            m_deviceModel->setCanMonitor(can);
        }
        if (m_loader->powerOnSelfTestOnStartup())
            QMetaObject::invokeMethod(this, "runPowerOnSelfTest", Qt::QueuedConnection);
#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
        setupWorkstationSession();
#endif
    } else {
        emit lastErrorChanged();
    }

    updateConnectionState();
    emit canLiveStatusLineChanged();
    return ok;
}

bool EquipmentConnection::initEcDeviceDatabase()
{
    if (!m_ecDeviceDb)
        return false;

    const QString dbDir = QDir(QCoreApplication::applicationDirPath()).absoluteFilePath(QStringLiteral("db"));
    QDir dir;
    if (!dir.exists(dbDir) && !dir.mkpath(dbDir)) {
        qWarning() << "[equipment.db] create db dir failed:" << dbDir;
        return false;
    }

    const QString dbPath = QDir(dbDir).absoluteFilePath(QStringLiteral("equipment_connection.db"));
    if (!m_ecDeviceDb->open(dbPath)) {
        qWarning() << "[equipment.db] open failed:" << m_ecDeviceDb->lastError();
        return false;
    }
    if (!m_ecDeviceDb->initSchema()) {
        qWarning() << "[equipment.db] init schema failed:" << m_ecDeviceDb->lastError();
        return false;
    }
    qInfo() << "[equipment.db] ready:" << dbPath;
    return true;
}

bool EquipmentConnection::sendCommand(const QByteArray &commandPayload, int frameId)
{
    if (!m_loader)
        return false;
    auto *transport = m_loader->transport();
    if (!transport || !transport->isOpen() || !m_protocolCodec)
        return false;

    const QByteArray payload = m_protocolCodec->encode(commandPayload);
    transport->write(payload, static_cast<uint32_t>(frameId));
    return true;
}

void EquipmentConnection::shutdown()
{
#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    teardownWorkstationSession();
#endif
    if (m_loader && m_loader->canManager())
        m_loader->canManager()->clearTelemetryJsonHandler();
    if (m_deviceModel)
        m_deviceModel->clear();
    if (m_loader)
        m_loader->shutdown();
    if (m_ecDeviceDb)
        m_ecDeviceDb->close();
    m_postState = QStringLiteral("idle");
    m_postReport.clear();
    emit postStateChanged();
    emit postReportChanged();
    updateConnectionState();
    emit lastErrorChanged();
}

QString EquipmentConnection::pluginLiveStatus(const QString &pluginId) const
{
    if (!m_loader || pluginId.isEmpty())
        return QString();
    for (IEquipmentPlugin *p : m_loader->plugins()) {
        if (p->pluginId() == pluginId)
            return p->liveStatusSummary();
    }
    return QString();
}

QVariantList EquipmentConnection::msTelemetryRows() const
{
    return m_catalog.msTableRows(m_msTelemetryValues);
}

QVariantList EquipmentConnection::lcTelemetryRows() const
{
    return m_catalog.lcTableRows(m_lcTelemetryValues);
}

void EquipmentConnection::mergeJsonTelemetry(const QJsonObject &root)
{
    if (root.contains(QStringLiteral("ms"))) {
        const QJsonObject o = root.value(QStringLiteral("ms")).toObject();
        for (auto it = o.begin(); it != o.end(); ++it)
            m_msTelemetryValues.insert(it.key(), it.value());
    }
    if (root.contains(QStringLiteral("lc"))) {
        const QJsonObject o = root.value(QStringLiteral("lc")).toObject();
        for (auto it = o.begin(); it != o.end(); ++it)
            m_lcTelemetryValues.insert(it.key(), it.value());
    }
}

void EquipmentConnection::onTelemetryJsonString(const QString &jsonUtf8)
{
    QJsonParseError err;
    const QJsonDocument doc = QJsonDocument::fromJson(jsonUtf8.toUtf8(), &err);
    if (err.error != QJsonParseError::NoError || !doc.isObject()) {
        qCWarning(eqTel) << "onTelemetryJsonString: second JSON parse failed:" << err.errorString()
                         << "offset" << err.offset << "utf16 size" << jsonUtf8.size();
        equipmentDiagAppend(QStringLiteral("mergeJson: SECOND parse FAILED %1 offset %2")
                                  .arg(err.errorString())
                                  .arg(err.offset));
        return;
    }
    const QJsonObject root = doc.object();
    mergeJsonTelemetry(root);
    qCDebug(eqTel) << "Merged JSON telemetry: MS keys" << m_msTelemetryValues.size() << "LC keys"
                   << m_lcTelemetryValues.size();
    static int s_mergeLogCount = 0;
    if (s_mergeLogCount < 5) {
        ++s_mergeLogCount;
        equipmentDiagAppend(QStringLiteral("mergeJson: MS keys %1 LC keys %2 (log %3/5)")
                                  .arg(m_msTelemetryValues.size())
                                  .arg(m_lcTelemetryValues.size())
                                  .arg(s_mergeLogCount));
    }
    emit telemetryTableChanged();
    emit deviceTelemetryChanged();
}

void EquipmentConnection::onTransportReadyRead(const QByteArray &rawPayload)
{
    if (!m_protocolCodec)
        return;
    const auto payloads = m_protocolCodec->feed(rawPayload);
    for (const auto &payload : payloads)
        emit protocolPayloadDecoded(payload);
}

void EquipmentConnection::onCanFrameForTelemetry(const CANFrame &frame)
{
    applyCanFrameToTelemetry(frame);
    emit telemetryTableChanged();
    emit deviceTelemetryChanged();
}

void EquipmentConnection::applyCanFrameToTelemetry(const CANFrame &frame)
{
    const uint32_t id = frame.frameId();
    const QByteArray d = frame.frameData();
    if (d.size() < static_cast<int>(2 * sizeof(float)))
        return;
    float a = 0.f;
    float b = 0.f;
    std::memcpy(&a, d.constData(), sizeof(float));
    std::memcpy(&b, d.constData() + sizeof(float), sizeof(float));

    switch (id) {
    case kMsVacuum:
        m_msTelemetryValues.insert(QStringLiteral("rough_vac"), QString::number(a, 'f', 3));
        m_msTelemetryValues.insert(QStringLiteral("high_vac"), QString::number(b, 'e', 2));
        break;
    case kMsIonSource:
        m_msTelemetryValues.insert(QStringLiteral("gas_temp"), QString::number(a, 'f', 1));
        m_msTelemetryValues.insert(QStringLiteral("gas_flow"), QString::number(b, 'f', 2));
        break;
    case kMsCapillary:
        m_msTelemetryValues.insert(QStringLiteral("capillary_voltage"), QString::number(a, 'f', 1));
        m_msTelemetryValues.insert(QStringLiteral("nebulizer"), QString::number(b, 'f', 2));
        break;
    case kMsOpticsCollision:
        m_msTelemetryValues.insert(QStringLiteral("fragmentor_dp"), QString::number(a, 'f', 1));
        m_msTelemetryValues.insert(QStringLiteral("cell_rf"), QString::number(b, 'f', 1));
        break;
    case kMsMasses:
        m_msTelemetryValues.insert(QStringLiteral("ms1_mass"), QString::number(a, 'f', 2));
        m_msTelemetryValues.insert(QStringLiteral("ms2_mass"), QString::number(b, 'f', 2));
        break;
    case kMsCeDetector:
        m_msTelemetryValues.insert(QStringLiteral("ce"), QString::number(a, 'f', 1));
        m_msTelemetryValues.insert(QStringLiteral("emv"), QString::number(b, 'f', 1));
        break;
    case kLcPump:
        m_lcTelemetryValues.insert(QStringLiteral("flow_rate"), QString::number(a, 'f', 3));
        m_lcTelemetryValues.insert(QStringLiteral("pump_pressure"), QString::number(b, 'f', 2));
        break;
    case kLcOven:
        m_lcTelemetryValues.insert(QStringLiteral("column_set_temp"), QString::number(a, 'f', 1));
        m_lcTelemetryValues.insert(QStringLiteral("column_actual_temp"), QString::number(b, 'f', 1));
        break;
    case kLcAutosampler:
        m_lcTelemetryValues.insert(QStringLiteral("sample_tray_temp"), QString::number(a, 'f', 1));
        m_lcTelemetryValues.insert(QStringLiteral("injection_volume"), QString::number(b, 'f', 1));
        break;
    case kLcMobilePhase:
        m_lcTelemetryValues.insert(QStringLiteral("mobile_phase_ratio"),
                                   QStringLiteral("%1%% A / %2%% B").arg(a, 0, 'f', 1).arg(b, 0, 'f', 1));
        break;
    default:
        break;
    }
}

void EquipmentConnection::runPowerOnSelfTest()
{
    if (!m_loader || !m_loader->canManager()) {
        m_postState = QStringLiteral("failed");
        m_postReport = tr("设备未初始化，无法自检");
        emit postStateChanged();
        emit postReportChanged();
        emit postFinished(false);
        return;
    }
    if (m_postState == QStringLiteral("running"))
        return;

    m_postState = QStringLiteral("running");
    m_postReport.clear();
    emit postStateChanged();
    emit postReportChanged();
    emit postStarted();

    QStringList lines;
    bool allOk = true;

    CANManager *can = m_loader->canManager();
    QString canErr;
    if (!can->isConnected())
        canErr = tr("未连接");
    if (!canErr.isEmpty())
        allOk = false;
    const QString canDetail = canErr.isEmpty() ? tr("链路正常") : canErr;
    emit postStepFinished(QStringLiteral("can"), canErr.isEmpty(), canDetail);
    lines << (canErr.isEmpty() ? tr("%1: %2").arg(tr("通信"), tr("通过")) : tr("%1: %2").arg(tr("通信"), canErr));

    for (IEquipmentPlugin *p : m_loader->plugins()) {
        QString err = p->powerOnSelfTest();
        const bool ok = err.isEmpty();
        if (!ok)
            allOk = false;
        emit postStepFinished(p->pluginId(), ok, ok ? tr("通过") : err);
        lines << (err.isEmpty() ? tr("%1: %2").arg(p->displayName(), tr("通过")) : tr("%1: %2").arg(p->displayName(), err));
    }

    m_postReport = lines.join(QLatin1Char('\n'));
    m_postState = allOk ? QStringLiteral("passed") : QStringLiteral("failed");
    emit postReportChanged();
    emit postStateChanged();
    emit postFinished(allOk);
}

CANManager *EquipmentConnection::canManager() const
{
    return m_loader ? m_loader->canManager() : nullptr;
}

bool EquipmentConnection::canConnected() const
{
    return m_loader && m_loader->canManager() && m_loader->canManager()->isConnected();
}

QString EquipmentConnection::lastError() const
{
    return m_loader ? m_loader->lastError() : QString();
}

QString EquipmentConnection::canLiveStatusLine() const
{
    if (!m_loader || !m_loader->canManager())
        return tr("通信未初始化");
    return m_loader->canManager()->liveTrafficLine();
}

void EquipmentConnection::updateConnectionState()
{
    emit canConnectedChanged();
    emit canLiveStatusLineChanged();
    emit deviceTelemetryChanged();
}

bool EquipmentConnection::workstationSupported() const
{
#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    return true;
#else
    return false;
#endif
}

#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)

void EquipmentConnection::onWorkstationRequestFinished(const QString &id, bool ok, const QString &msg)
{
    emit workstationTrace(QStringLiteral("%1 [%2] %3")
                              .arg(ok ? QStringLiteral("OK") : QStringLiteral("FAIL"), id.left(8), msg));
}

void EquipmentConnection::onWorkstationVersionReceived(const Workstation::VersionResponseMessage &v)
{
    emit workstationTrace(QStringLiteral("Version: %1 v%2.%3.%4 build=%5 SN=%6")
                              .arg(QString::fromStdString(v.name()))
                              .arg(v.major())
                              .arg(v.minor())
                              .arg(v.subminor())
                              .arg(QString::fromStdString(v.build()))
                              .arg(QString::fromStdString(v.serial())));
}

void EquipmentConnection::onWorkstationLogReceived(int level, const QString &msg)
{
    emit workstationTrace(QStringLiteral("LOG[%1] %2").arg(level).arg(msg));
}

void EquipmentConnection::onWorkstationDataReceived(const Workstation::DataResponse &d)
{
    emit workstationTrace(
        QStringLiteral("DataResponse: len=%1 points=%2").arg(d.length()).arg(d.primary_size()));
}

void EquipmentConnection::onWorkstationCommandResponseReceived(const QString &r)
{
    emit workstationTrace(QStringLiteral("CmdResp: %1").arg(r));
}

void EquipmentConnection::onWorkstationStatusUpdated(const Workstation::StatusResponseMessage &s)
{
    emit workstationTrace(QStringLiteral("Status: state=%1 mode=%2").arg(s.state()).arg(s.mode()));
}

void EquipmentConnection::bindWorkstationSignals(WorkstationService *ws)
{
    // 不可对 lambda 使用 Qt::UniqueConnection（调试版会 qt_assert）；须在成员函数内对私有槽取 PMF
    QObject::disconnect(ws, &WorkstationService::requestFinished, this,
                        &EquipmentConnection::onWorkstationRequestFinished);
    QObject::connect(ws, &WorkstationService::requestFinished, this,
                     &EquipmentConnection::onWorkstationRequestFinished, Qt::UniqueConnection);
    QObject::disconnect(ws, &WorkstationService::versionReceived, this,
                        &EquipmentConnection::onWorkstationVersionReceived);
    QObject::connect(ws, &WorkstationService::versionReceived, this,
                       &EquipmentConnection::onWorkstationVersionReceived, Qt::UniqueConnection);
    QObject::disconnect(ws, &WorkstationService::logReceived, this,
                        &EquipmentConnection::onWorkstationLogReceived);
    QObject::connect(ws, &WorkstationService::logReceived, this,
                     &EquipmentConnection::onWorkstationLogReceived, Qt::UniqueConnection);
    QObject::disconnect(ws, &WorkstationService::dataReceived, this,
                        &EquipmentConnection::onWorkstationDataReceived);
    QObject::connect(ws, &WorkstationService::dataReceived, this,
                     &EquipmentConnection::onWorkstationDataReceived, Qt::UniqueConnection);
    QObject::disconnect(ws, &WorkstationService::commandResponseReceived, this,
                        &EquipmentConnection::onWorkstationCommandResponseReceived);
    QObject::connect(ws, &WorkstationService::commandResponseReceived, this,
                     &EquipmentConnection::onWorkstationCommandResponseReceived, Qt::UniqueConnection);
    QObject::disconnect(ws, &WorkstationService::statusUpdated, this,
                        &EquipmentConnection::onWorkstationStatusUpdated);
    QObject::connect(ws, &WorkstationService::statusUpdated, this,
                     &EquipmentConnection::onWorkstationStatusUpdated, Qt::UniqueConnection);
}

void EquipmentConnection::emitWorkstationSessionTraceAfterOpen()
{
    if (!m_loader || !m_loader->canManager())
        return;
    CANManager *can = m_loader->canManager();
    if (can->isConnected())
        emit workstationTrace(tr("Workstation: 已附着传输，TCP 已连接"));
    else if (can->shouldSkipDuplicateInit())
        emit workstationTrace(tr("Workstation: 已附着传输，TCP 正在连接…"));
    else {
        const QString detail = can->tcpConnectionDiagnostic();
        emit workstationTrace(tr("Workstation: 已附着传输，但 TCP 未连接。%1")
                                  .arg(detail.isEmpty() ? tr("请检查对端服务或点「重连传输」。") : detail));
        const bool networkErr = (can->tcpLastSocketErrorCode() == static_cast<int>(QAbstractSocket::NetworkError))
                                || detail.contains(QLatin1String("NetworkError"));
        if (networkErr) {
            emit workstationTrace(
                tr("说明：NetworkError 多为建连阶段被系统拦截或路由问题；若终端 nc 可连而此处仍失败，"
                   "请确认「本地网络」授权的是当前运行的同一可执行文件（可从关于/日志查看路径），"
                   "并尝试在终端直接运行 build 目录下的 host-daemon 对比。"));
        }
    }
}

void EquipmentConnection::setupWorkstationSession()
{
    if (!m_loader || !m_loader->transport())
        return;
    if (!m_workstation)
        m_workstation = std::make_unique<WorkstationService>(this);
    bindWorkstationSignals(m_workstation.get());
    m_workstation->setTransport(m_loader->transport());
    if (!m_workstation->openSession())
        emit workstationTrace(tr("Workstation: openSession 失败"));
    else
        QTimer::singleShot(400, this, [this] { emitWorkstationSessionTraceAfterOpen(); });
}

void EquipmentConnection::teardownWorkstationSession()
{
    m_wsStressTimer.stop();
    if (m_workstation)
        m_workstation->detachTransport();
    m_workstation.reset();
}

void EquipmentConnection::workstationAttachSession()
{
    if (!m_loader || !m_loader->transport()) {
        emit workstationTrace(tr("Workstation: 无可用传输"));
        return;
    }
    if (!m_workstation)
        m_workstation = std::make_unique<WorkstationService>(this);
    bindWorkstationSignals(m_workstation.get());
    m_workstation->setTransport(m_loader->transport());
    if (!m_workstation->openSession())
        emit workstationTrace(tr("Workstation: 重新附着失败"));
    else
        QTimer::singleShot(400, this, [this] { emitWorkstationSessionTraceAfterOpen(); });
}

void EquipmentConnection::workstationDisconnectTransport()
{
    m_wsStressTimer.stop();
    if (m_workstation)
        m_workstation->detachTransport();
    if (m_loader && m_loader->transport())
        m_loader->transport()->close();
    emit workstationTrace(tr("传输已断开（Workstation 已解绑）"));
}

bool EquipmentConnection::workstationReconnectTransport()
{
    m_wsStressTimer.stop();
    if (m_workstation)
        m_workstation->detachTransport();
    if (!m_loader || !m_loader->reconnectTransport()) {
        emit workstationTrace(tr("重连失败"));
        return false;
    }
    if (!m_workstation)
        m_workstation = std::make_unique<WorkstationService>(this);
    bindWorkstationSignals(m_workstation.get());
    m_workstation->setTransport(m_loader->transport());
    const bool ok = m_workstation->openSession();
    if (ok) {
        emit workstationTrace(tr("传输已重连"));
        QTimer::singleShot(400, this, [this] { emitWorkstationSessionTraceAfterOpen(); });
    } else
        emit workstationTrace(tr("传输已连接但 openSession 失败"));
    return ok;
}

QString EquipmentConnection::workstationRequestVersion(int timeoutMs)
{
    if (!m_workstation)
        return {};
    const QString id = m_workstation->requestVersion(timeoutMs);
    emit workstationTrace(tr("→ Version 请求 id=%1").arg(id.left(8)));
    return id;
}

QString EquipmentConnection::workstationStart(int timeoutMs)
{
    if (!m_workstation)
        return {};
    const QString id = m_workstation->start(timeoutMs);
    emit workstationTrace(tr("→ Start id=%1").arg(id.left(8)));
    return id;
}

QString EquipmentConnection::workstationPause(int timeoutMs)
{
    if (!m_workstation)
        return {};
    const QString id = m_workstation->pause(timeoutMs);
    emit workstationTrace(tr("→ Pause id=%1").arg(id.left(8)));
    return id;
}

QString EquipmentConnection::workstationStop(int timeoutMs)
{
    if (!m_workstation)
        return {};
    const QString id = m_workstation->stop(timeoutMs);
    emit workstationTrace(tr("→ Stop id=%1").arg(id.left(8)));
    return id;
}

QString EquipmentConnection::workstationRunCommand(const QString &command, int timeoutMs)
{
    if (!m_workstation)
        return {};
    const QString id = m_workstation->runCommand(command, timeoutMs);
    emit workstationTrace(tr("→ Command id=%1 cmd=%2").arg(id.left(8), command));
    return id;
}

QString EquipmentConnection::workstationReadData(int start, int length, int timeoutMs)
{
    if (!m_workstation)
        return {};
    const QString id = m_workstation->readData(start, length, timeoutMs);
    emit workstationTrace(tr("→ DataRequest id=%1 len=%2").arg(id.left(8)).arg(length));
    return id;
}

QString EquipmentConnection::workstationGetConfigure(int timeoutMs)
{
    if (!m_workstation)
        return {};
    const QString id = m_workstation->getConfigure(timeoutMs);
    emit workstationTrace(tr("→ GetConfigure id=%1").arg(id.left(8)));
    return id;
}

void EquipmentConnection::workstationStressStart(int intervalMs, int iterations)
{
    m_wsStressRemaining = iterations;
    m_wsStressTimer.setInterval(qMax(200, intervalMs));
    m_wsStressTimer.start();
    emit workstationTrace(tr("[stress] 开始 interval=%1ms iterations=%2（≤0 为无限，需手动停止）")
                              .arg(intervalMs)
                              .arg(iterations));
}

void EquipmentConnection::workstationStressStop()
{
    m_wsStressTimer.stop();
    emit workstationTrace(tr("[stress] 已停止"));
}

#else // !MS_EC_WORKSTATION_PROTO_ENABLED

void EquipmentConnection::workstationAttachSession() {}
void EquipmentConnection::workstationDisconnectTransport() {}
bool EquipmentConnection::workstationReconnectTransport()
{
    return false;
}
QString EquipmentConnection::workstationRequestVersion(int)
{
    return {};
}
QString EquipmentConnection::workstationStart(int)
{
    return {};
}
QString EquipmentConnection::workstationPause(int)
{
    return {};
}
QString EquipmentConnection::workstationStop(int)
{
    return {};
}
QString EquipmentConnection::workstationRunCommand(const QString &, int)
{
    return {};
}
QString EquipmentConnection::workstationReadData(int, int, int)
{
    return {};
}
QString EquipmentConnection::workstationGetConfigure(int)
{
    return {};
}
void EquipmentConnection::workstationStressStart(int, int) {}
void EquipmentConnection::workstationStressStop() {}

#endif

} // namespace Ms
