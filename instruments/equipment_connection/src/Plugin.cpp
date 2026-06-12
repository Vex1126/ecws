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
#include <QtCore/QJsonArray>
#include <QtCore/QJsonObject>
#include <QtCore/QJsonParseError>
#include <QtCore/QLoggingCategory>
#include <QtCore/QMetaObject>
#include <QtCore/QTimer>
#include <QtCore/QDataStream>
#include <QtNetwork/QLocalSocket>
#include <QtNetwork/QAbstractSocket>
#include "DaemonIdentityLoader.h"
#include <cmath>
#include <cstdint>
#include <cstring>

#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
#include "workstation/WorkstationService.h"
#include "workstation_.pb.h"

namespace {
void applyWorkstationLinkOptions(Ms::WorkstationService *ws, Ms::EquipmentPluginLoader *loader)
{
    if (!ws || !loader)
        return;
    ws->setLinkIdentityAddress(loader->tcpRemoteHost());
    ws->setLinkTakeoverEnabled(true);
}
} // namespace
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

#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
double pickDouble(const QVariantMap &m, const QStringList &keys, double defaultValue)
{
    for (const QString &k : keys) {
        if (!m.contains(k))
            continue;
        bool ok = false;
        const double v = m.value(k).toDouble(&ok);
        if (ok)
            return v;
    }
    return defaultValue;
}

int pickInt(const QVariantMap &m, const QStringList &keys, int defaultValue)
{
    for (const QString &k : keys) {
        if (!m.contains(k))
            continue;
        bool ok = false;
        const int v = m.value(k).toInt(&ok);
        if (ok)
            return v;
    }
    return defaultValue;
}

bool pickBool(const QVariantMap &m, const QStringList &keys, bool defaultValue)
{
    for (const QString &k : keys) {
        if (!m.contains(k))
            continue;
        const QVariant v = m.value(k);
        if (v.metaType().id() == QMetaType::Bool)
            return v.toBool();
        const QString s = v.toString().trimmed().toLower();
        if (s == QLatin1String("1") || s == QLatin1String("true") || s == QLatin1String("yes"))
            return true;
        if (s == QLatin1String("0") || s == QLatin1String("false") || s == QLatin1String("no"))
            return false;
    }
    return defaultValue;
}

QString pickString(const QVariantMap &m, const QStringList &keys, const QString &defaultValue)
{
    for (const QString &k : keys) {
        const QString s = m.value(k).toString().trimmed();
        if (!s.isEmpty())
            return s;
    }
    return defaultValue;
}

Workstation::SCAN_DIR toScanDir(const QString &v)
{
    const QString s = v.trimmed().toUpper();
    if (s == QLatin1String("NEG") || s == QLatin1String("DIR_NEG") || s == QLatin1String("-1") ||
        s == QLatin1String("1")) {
        return Workstation::DIR_NEG;
    }
    return Workstation::DIR_POS;
}

Workstation::SENSITIVITY toSensitivity(const QString &value)
{
    const QString s = value.trimmed().toUpper();
    if (s == QLatin1String("SENS_1PA_V") || s == QLatin1String("1PA/V"))
        return Workstation::SENS_1PA_V;
    if (s == QLatin1String("SENS_10PA_V") || s == QLatin1String("10PA/V"))
        return Workstation::SENS_10PA_V;
    if (s == QLatin1String("SENS_100PA_V") || s == QLatin1String("100PA/V"))
        return Workstation::SENS_100PA_V;
    if (s == QLatin1String("SENS_1NA_V") || s == QLatin1String("1NA/V"))
        return Workstation::SENS_1NA_V;
    if (s == QLatin1String("SENS_10NA_V") || s == QLatin1String("10NA/V"))
        return Workstation::SENS_10NA_V;
    if (s == QLatin1String("SENS_100NA_V") || s == QLatin1String("100NA/V"))
        return Workstation::SENS_100NA_V;
    if (s == QLatin1String("SENS_1UA_V") || s == QLatin1String("1UA/V") || s == QLatin1String("1UA"))
        return Workstation::SENS_1UA_V;
    if (s == QLatin1String("SENS_10UA_V") || s == QLatin1String("10UA/V") || s == QLatin1String("10UA"))
        return Workstation::SENS_10UA_V;
    if (s == QLatin1String("SENS_100UA_V") || s == QLatin1String("100UA/V") || s == QLatin1String("100UA"))
        return Workstation::SENS_100UA_V;
    if (s == QLatin1String("SENS_1MA_V") || s == QLatin1String("1MA/V") || s == QLatin1String("1MA"))
        return Workstation::SENS_1MA_V;
    if (s == QLatin1String("SENS_10MA_V") || s == QLatin1String("10MA/V") || s == QLatin1String("10MA"))
        return Workstation::SENS_10MA_V;
    if (s == QLatin1String("SENS_100MA_V") || s == QLatin1String("100MA/V") || s == QLatin1String("100MA"))
        return Workstation::SENS_100MA_V;
    if (s == QLatin1String("SENS_1NC_V") || s == QLatin1String("1NC/V"))
        return Workstation::SENS_1NC_V;
    if (s == QLatin1String("SENS_10NC_V") || s == QLatin1String("10NC/V"))
        return Workstation::SENS_10NC_V;
    if (s == QLatin1String("SENS_100NC_V") || s == QLatin1String("100NC/V"))
        return Workstation::SENS_100NC_V;
    if (s == QLatin1String("SENS_1UC_V") || s == QLatin1String("1UC/V"))
        return Workstation::SENS_1UC_V;
    return Workstation::SENS_100UA_V;
}

QString fromScanDir(Workstation::SCAN_DIR d)
{
    return d == Workstation::DIR_NEG ? QStringLiteral("NEG") : QStringLiteral("POS");
}

QString fromSensitivity(Workstation::SENSITIVITY s)
{
    switch (s) {
    case Workstation::SENS_1PA_V: return QStringLiteral("SENS_1PA_V");
    case Workstation::SENS_10PA_V: return QStringLiteral("SENS_10PA_V");
    case Workstation::SENS_100PA_V: return QStringLiteral("SENS_100PA_V");
    case Workstation::SENS_1NA_V: return QStringLiteral("SENS_1NA_V");
    case Workstation::SENS_10NA_V: return QStringLiteral("SENS_10NA_V");
    case Workstation::SENS_100NA_V: return QStringLiteral("SENS_100NA_V");
    case Workstation::SENS_1UA_V: return QStringLiteral("SENS_1UA_V");
    case Workstation::SENS_10UA_V: return QStringLiteral("SENS_10UA_V");
    case Workstation::SENS_100UA_V: return QStringLiteral("SENS_100UA_V");
    case Workstation::SENS_1MA_V: return QStringLiteral("SENS_1MA_V");
    case Workstation::SENS_10MA_V: return QStringLiteral("SENS_10MA_V");
    case Workstation::SENS_100MA_V: return QStringLiteral("SENS_100MA_V");
    case Workstation::SENS_1NC_V: return QStringLiteral("SENS_1NC_V");
    case Workstation::SENS_10NC_V: return QStringLiteral("SENS_10NC_V");
    case Workstation::SENS_100NC_V: return QStringLiteral("SENS_100NC_V");
    case Workstation::SENS_1UC_V: return QStringLiteral("SENS_1UC_V");
    default: return QStringLiteral("SENS_100UA_V");
    }
}

QString makeConfigErrorText(const QString &mode, const QString &field, const QString &detail)
{
    return QStringLiteral("[%1] 参数错误: %2 (%3)").arg(mode, field, detail);
}

bool validateFiniteRange(const QString &mode, const QString &field, double value, double minValue, double maxValue,
                         QString *error)
{
    if (!std::isfinite(value)) {
        if (error)
            *error = makeConfigErrorText(mode, field, QStringLiteral("必须是有限数值"));
        return false;
    }
    if (value < minValue || value > maxValue) {
        if (error) {
            *error = makeConfigErrorText(mode, field, QStringLiteral("超出范围 [%1, %2]")
                                                       .arg(minValue, 0, 'f', 6)
                                                       .arg(maxValue, 0, 'f', 6));
        }
        return false;
    }
    return true;
}

bool validateIntRange(const QString &mode, const QString &field, int value, int minValue, int maxValue, QString *error)
{
    if (value < minValue || value > maxValue) {
        if (error)
            *error = makeConfigErrorText(mode, field, QStringLiteral("超出范围 [%1, %2]").arg(minValue).arg(maxValue));
        return false;
    }
    return true;
}

void clearConfigureOneof(Workstation::ConfigureMessage *cfg)
{
    if (!cfg)
        return;
    cfg->clear_cv();
    cfg->clear_lsv();
    cfg->clear_scv();
    cfg->clear_tafel();
    cfg->clear_ca();
    cfg->clear_cc();
    cfg->clear_dpv();
    cfg->clear_npv();
    cfg->clear_dnpv();
    cfg->clear_swv();
    cfg->clear_it();
    cfg->clear_be();
    cfg->clear_dpa();
    cfg->clear_step();
    cfg->clear_ocpt();
    cfg->clear_psa();
    cfg->clear_ssf();
}

void prepareConfigureForMode(Workstation::ConfigureMessage *cfg, Workstation::Mode mode)
{
    clearConfigureOneof(cfg);
    cfg->set_mode(mode);
}

bool validateCvParams(const QVariantMap &params, QString *error)
{
    const QString mode = QStringLiteral("CV");
    const double initE = pickDouble(params, {QStringLiteral("init_e")}, 0.0);
    const double finalE = pickDouble(params, {QStringLiteral("final_e")}, 0.8);
    const double highE = pickDouble(params, {QStringLiteral("high_e")}, qMax(initE, finalE));
    const double lowE = pickDouble(params, {QStringLiteral("low_e")}, qMin(initE, finalE));
    const double scanRate = pickDouble(params, {QStringLiteral("scan_rate")}, 0.05);
    const double sampleInterval = pickDouble(params, {QStringLiteral("sample_interval")}, 0.001);
    const int segments = pickInt(params, {QStringLiteral("segments"), QStringLiteral("cycles")}, 2);
    const int quietTime = pickInt(params, {QStringLiteral("quiet_time")}, 2);

    if (!validateFiniteRange(mode, QStringLiteral("init_e"), initE, -10.0, 10.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("final_e"), finalE, -10.0, 10.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("high_e"), highE, -10.0, 10.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("low_e"), lowE, -10.0, 10.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("scan_rate"), scanRate, 1e-6, 100.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("sample_interval"), sampleInterval, 1e-6, 60.0, error) ||
        !validateIntRange(mode, QStringLiteral("segments"), segments, 1, 1000, error) ||
        !validateIntRange(mode, QStringLiteral("quiet_time"), quietTime, 0, 86400, error)) {
        return false;
    }

    if (highE < lowE) {
        if (error)
            *error = makeConfigErrorText(mode, QStringLiteral("high_e/low_e"), QStringLiteral("必须满足 high_e >= low_e"));
        return false;
    }
    if (initE < lowE || initE > highE) {
        if (error)
            *error = makeConfigErrorText(mode, QStringLiteral("init_e"), QStringLiteral("必须落在 [low_e, high_e]"));
        return false;
    }
    if (finalE < lowE || finalE > highE) {
        if (error)
            *error = makeConfigErrorText(mode, QStringLiteral("final_e"), QStringLiteral("必须落在 [low_e, high_e]"));
        return false;
    }
    return true;
}

bool validateLsvParams(const QVariantMap &params, QString *error)
{
    const QString mode = QStringLiteral("LSV");
    const double initE = pickDouble(params, {QStringLiteral("init_e")}, 0.0);
    const double finalE = pickDouble(params, {QStringLiteral("final_e")}, 0.8);
    const double scanRate = pickDouble(params, {QStringLiteral("scan_rate")}, 0.05);
    const double sampleInterval = pickDouble(params, {QStringLiteral("sample_interval")}, 0.001);
    const int quietTime = pickInt(params, {QStringLiteral("quiet_time")}, 2);

    return validateFiniteRange(mode, QStringLiteral("init_e"), initE, -10.0, 10.0, error) &&
           validateFiniteRange(mode, QStringLiteral("final_e"), finalE, -10.0, 10.0, error) &&
           validateFiniteRange(mode, QStringLiteral("scan_rate"), scanRate, 1e-6, 100.0, error) &&
           validateFiniteRange(mode, QStringLiteral("sample_interval"), sampleInterval, 1e-6, 60.0, error) &&
           validateIntRange(mode, QStringLiteral("quiet_time"), quietTime, 0, 86400, error);
}

bool validateCaParams(const QVariantMap &params, QString *error)
{
    const QString mode = QStringLiteral("CA");
    const double initE = pickDouble(params, {QStringLiteral("init_e")}, 0.0);
    const double highE = pickDouble(params, {QStringLiteral("high_e")}, 0.1);
    const double lowE = pickDouble(params, {QStringLiteral("low_e")}, -0.1);
    const double pulseWidth = pickDouble(params, {QStringLiteral("pulse_width")}, 0.1);
    const double sampleInterval = pickDouble(params, {QStringLiteral("sample_interval"), QStringLiteral("sample_itvl")},
                                             0.001);
    const int numOfSteps = pickInt(params, {QStringLiteral("num_of_steps")}, 1);
    const int quietTime = pickInt(params, {QStringLiteral("quiet_time")}, 2);

    if (!validateFiniteRange(mode, QStringLiteral("init_e"), initE, -10.0, 10.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("high_e"), highE, -10.0, 10.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("low_e"), lowE, -10.0, 10.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("pulse_width"), pulseWidth, 1e-6, 3600.0, error) ||
        !validateFiniteRange(mode, QStringLiteral("sample_interval"), sampleInterval, 1e-6, 60.0, error) ||
        !validateIntRange(mode, QStringLiteral("num_of_steps"), numOfSteps, 1, 1000000, error) ||
        !validateIntRange(mode, QStringLiteral("quiet_time"), quietTime, 0, 86400, error)) {
        return false;
    }
    if (highE < lowE) {
        if (error)
            *error = makeConfigErrorText(mode, QStringLiteral("high_e/low_e"), QStringLiteral("必须满足 high_e >= low_e"));
        return false;
    }
    return true;
}

bool validateItParams(const QVariantMap &params, QString *error)
{
    const QString mode = QStringLiteral("IT");
    const double initE = pickDouble(params, {QStringLiteral("init_e")}, 0.0);
    const double sampleInterval = pickDouble(params, {QStringLiteral("sample_interval"), QStringLiteral("sample_itvl")},
                                             0.1);
    const double runTime = pickDouble(params, {QStringLiteral("run_time")}, 60.0);
    const int quietTime = pickInt(params, {QStringLiteral("quiet_time")}, 2);
    const int scalesDuringRun = pickInt(params, {QStringLiteral("scales_during_run")}, 1);

    return validateFiniteRange(mode, QStringLiteral("init_e"), initE, -10.0, 10.0, error) &&
           validateFiniteRange(mode, QStringLiteral("sample_interval"), sampleInterval, 1e-6, 60.0, error) &&
           validateFiniteRange(mode, QStringLiteral("run_time"), runTime, 1e-6, 86400.0, error) &&
           validateIntRange(mode, QStringLiteral("quiet_time"), quietTime, 0, 86400, error) &&
           validateIntRange(mode, QStringLiteral("scales_during_run"), scalesDuringRun, 0, 1000000, error);
}

QVariantMap cvFromConfigureMessage(const Workstation::ConfigureMessage &cfg)
{
    QVariantMap out;
    if (!cfg.has_cv())
        return out;
    const Workstation::Cv &cv = cfg.cv();
    out.insert(QStringLiteral("init_e"), cv.init_e());
    out.insert(QStringLiteral("final_e"), cv.final_e());
    out.insert(QStringLiteral("high_e"), cv.high_e());
    out.insert(QStringLiteral("low_e"), cv.low_e());
    out.insert(QStringLiteral("scan_dir"), fromScanDir(cv.scan_dir()));
    out.insert(QStringLiteral("scan_rate"), cv.scan_rate());
    out.insert(QStringLiteral("segments"), static_cast<int>(cv.segments()));
    out.insert(QStringLiteral("sample_interval"), cv.sample_interval());
    out.insert(QStringLiteral("quiet_time"), static_cast<int>(cv.quiet_time()));
    out.insert(QStringLiteral("sensitivity"), fromSensitivity(cv.sensitivity()));
    out.insert(QStringLiteral("auto_sensitivity"), cv.auto_sensitivity());
    out.insert(QStringLiteral("enable_final_e"), cv.enable_final_e());
    out.insert(QStringLiteral("aux_signal"), cv.aux_signal());
    return out;
}

bool almostEqual(const QVariant &a, const QVariant &b, double eps = 1e-6)
{
    bool oka = false;
    bool okb = false;
    const double da = a.toDouble(&oka);
    const double db = b.toDouble(&okb);
    if (oka && okb)
        return qAbs(da - db) <= eps;
    return QString::fromUtf8(QJsonDocument::fromVariant(a).toJson(QJsonDocument::Compact))
        == QString::fromUtf8(QJsonDocument::fromVariant(b).toJson(QJsonDocument::Compact));
}

void sendApplyCvResultToPrimary(const QString &setReqId, const QVariantMap &actual, const QVariantList &diffs, bool ok)
{
    QLocalSocket socket;
    socket.connectToServer(DaemonIdentityLoader::loadFromAppDir().ipcServerName);
    if (!socket.waitForConnected(3000))
        return;

    QJsonObject payload;
    payload.insert(QStringLiteral("command"), QStringLiteral("applyCvConfigResult"));
    payload.insert(QStringLiteral("process"), QStringLiteral("mshost-primary"));
    payload.insert(QStringLiteral("requestId"), setReqId);
    payload.insert(QStringLiteral("ok"), ok);
    payload.insert(QStringLiteral("actualParams"), QJsonObject::fromVariantMap(actual));
    payload.insert(QStringLiteral("diffs"), QJsonArray::fromVariantList(diffs));

    QJsonObject obj;
    obj.insert(QStringLiteral("fromProcess"), 2); // Device
    obj.insert(QStringLiteral("toProcess"), 1);   // Daemon
    obj.insert(QStringLiteral("messageType"), 3); // ControlCommand
    obj.insert(QStringLiteral("payload"), payload);

    const QByteArray data = QJsonDocument(obj).toJson(QJsonDocument::Compact);
    QByteArray packet;
    QDataStream stream(&packet, QIODevice::WriteOnly);
    stream.setVersion(QDataStream::Qt_6_0);
    stream << static_cast<quint32>(data.size());
    packet.append(data);
    socket.write(packet);
    socket.flush();
    socket.waitForBytesWritten(1500);
    socket.disconnectFromServer();
}
#endif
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
    const QString rawCmd = m_wsRawRequestById.take(id);
    if (!rawCmd.isEmpty()) {
        emit workstationTrace(QStringLiteral("RawRequest[%1]: %2").arg(id.left(8), rawCmd));
    }
    emit workstationTrace(QStringLiteral("%1 [%2] %3")
                              .arg(ok ? QStringLiteral("OK") : QStringLiteral("FAIL"), id.left(8), msg));
    emit workstationTrace(QStringLiteral("RawResponse[%1]: ok=%2 result=%3")
                              .arg(id.left(8))
                              .arg(ok ? QStringLiteral("true") : QStringLiteral("false"))
                              .arg(msg));

    if (ok && m_wsExpectedCvBySetReqId.contains(id) && m_workstation) {
        const QString getId = m_workstation->getConfigure(3000);
        if (!getId.isEmpty()) {
            m_wsSetReqIdByGetReqId.insert(getId, id);
            emit workstationTrace(QStringLiteral("→ Auto GetConfigure after set id=%1 getId=%2")
                                      .arg(id.left(8), getId.left(8)));
        }
    }
    if (ok && m_wsSetReqIdByGetReqId.contains(id)) {
        const QString setReqId = m_wsSetReqIdByGetReqId.take(id);
        m_wsAwaitingConfigureSetReqIds.enqueue(setReqId);
    }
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

void EquipmentConnection::onWorkstationConfigureReceived(const Workstation::ConfigureMessage &cfg)
{
    if (!cfg.has_mode() || cfg.mode() != Workstation::MODE_CV || !cfg.has_cv()) {
        emit workstationTrace(QStringLiteral("GetConfigureResponse: mode=%1 (skip non-CV compare)").arg(cfg.mode()));
        return;
    }
    if (m_wsAwaitingConfigureSetReqIds.isEmpty()) {
        emit workstationTrace(QStringLiteral("GetConfigureResponse(CV): no pending set request"));
        return;
    }
    const QString setReqId = m_wsAwaitingConfigureSetReqIds.dequeue();
    const QVariantMap expected = m_wsExpectedCvBySetReqId.take(setReqId);
    const QVariantMap actual = cvFromConfigureMessage(cfg);
    QVariantList diffs;

    for (auto it = actual.begin(); it != actual.end(); ++it) {
        const QString key = it.key();
        const QVariant ev = expected.value(key);
        const QVariant av = it.value();
        if (!expected.contains(key) || almostEqual(ev, av))
            continue;
        QVariantMap d;
        d.insert(QStringLiteral("key"), key);
        d.insert(QStringLiteral("expected"), ev);
        d.insert(QStringLiteral("actual"), av);
        diffs.push_back(d);
        emit workstationTrace(QStringLiteral("CV diff[%1] expected=%2 actual=%3")
                                  .arg(key, ev.toString(), av.toString()));
    }
    if (diffs.isEmpty())
        emit workstationTrace(QStringLiteral("CV compare[%1]: no diff, UI will use GetConfigureResponse")
                                  .arg(setReqId.left(8)));
    sendApplyCvResultToPrimary(setReqId, actual, diffs, true);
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
    QObject::disconnect(ws, &WorkstationService::configureReceived, this,
                        &EquipmentConnection::onWorkstationConfigureReceived);
    QObject::connect(ws, &WorkstationService::configureReceived, this,
                     &EquipmentConnection::onWorkstationConfigureReceived, Qt::UniqueConnection);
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
                   "并尝试在终端直接运行 build 目录下的 ecws-daemon 对比。"));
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
#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    applyWorkstationLinkOptions(m_workstation.get(), m_loader);
#endif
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
#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    applyWorkstationLinkOptions(m_workstation.get(), m_loader);
#endif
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
#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    applyWorkstationLinkOptions(m_workstation.get(), m_loader);
#endif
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

QString EquipmentConnection::workstationApplyCvConfig(const QVariantMap &cvParams, int timeoutMs)
{
    if (!m_workstation)
        return {};

    QString error;
    if (!validateCvParams(cvParams, &error)) {
        emit workstationTrace(QStringLiteral("✗ %1").arg(error));
        return {};
    }

    Workstation::ConfigureMessage cfg;
    prepareConfigureForMode(&cfg, Workstation::MODE_CV);

    const double initE = pickDouble(cvParams, {QStringLiteral("init_e")}, 0.0);
    const double finalE = pickDouble(cvParams, {QStringLiteral("final_e")}, 0.8);
    const double highE = pickDouble(cvParams, {QStringLiteral("high_e")}, qMax(initE, finalE));
    const double lowE = pickDouble(cvParams, {QStringLiteral("low_e")}, qMin(initE, finalE));
    const int segments = pickInt(cvParams, {QStringLiteral("segments"), QStringLiteral("cycles")}, 2);

    Workstation::Cv *cv = cfg.mutable_cv();
    cv->set_init_e(static_cast<float>(initE));
    cv->set_final_e(static_cast<float>(finalE));
    cv->set_high_e(static_cast<float>(highE));
    cv->set_low_e(static_cast<float>(lowE));
    cv->set_scan_dir(toScanDir(pickString(cvParams, {QStringLiteral("scan_dir")}, QStringLiteral("POS"))));
    cv->set_scan_rate(static_cast<float>(pickDouble(cvParams, {QStringLiteral("scan_rate")}, 0.05)));
    cv->set_segments(static_cast<quint32>(qMax(1, segments)));
    cv->set_sample_interval(
        static_cast<float>(pickDouble(cvParams, {QStringLiteral("sample_interval")}, 0.001)));
    cv->set_quiet_time(
        static_cast<quint32>(qMax(0, pickInt(cvParams, {QStringLiteral("quiet_time")}, 2))));
    cv->set_sensitivity(
        toSensitivity(pickString(cvParams, {QStringLiteral("sensitivity"), QStringLiteral("current_range")},
                                 QStringLiteral("SENS_100UA_V"))));
    cv->set_auto_sensitivity(pickBool(cvParams, {QStringLiteral("auto_sensitivity")}, false));
    cv->set_enable_final_e(pickBool(cvParams, {QStringLiteral("enable_final_e")}, false));
    cv->set_aux_signal(pickBool(cvParams, {QStringLiteral("aux_signal")}, false));

    Workstation::Message req;
    req.set_type(Workstation::TypeSetConfigureRequest);
    *req.mutable_configure() = cfg;

    QVariantMap expected;
    expected.insert(QStringLiteral("init_e"), initE);
    expected.insert(QStringLiteral("final_e"), finalE);
    expected.insert(QStringLiteral("high_e"), highE);
    expected.insert(QStringLiteral("low_e"), lowE);
    expected.insert(QStringLiteral("scan_dir"),
                    fromScanDir(toScanDir(pickString(cvParams, {QStringLiteral("scan_dir")}, QStringLiteral("POS")))));
    expected.insert(QStringLiteral("scan_rate"), pickDouble(cvParams, {QStringLiteral("scan_rate")}, 0.05));
    expected.insert(QStringLiteral("segments"), qMax(1, segments));
    expected.insert(QStringLiteral("sample_interval"),
                    pickDouble(cvParams, {QStringLiteral("sample_interval")}, 0.001));
    expected.insert(QStringLiteral("quiet_time"),
                    qMax(0, pickInt(cvParams, {QStringLiteral("quiet_time")}, 2)));
    expected.insert(QStringLiteral("sensitivity"),
                    fromSensitivity(toSensitivity(
                        pickString(cvParams, {QStringLiteral("sensitivity"), QStringLiteral("current_range")},
                                   QStringLiteral("SENS_100UA_V")))));
    expected.insert(QStringLiteral("auto_sensitivity"),
                    pickBool(cvParams, {QStringLiteral("auto_sensitivity")}, false));
    expected.insert(QStringLiteral("enable_final_e"),
                    pickBool(cvParams, {QStringLiteral("enable_final_e")}, false));
    expected.insert(QStringLiteral("aux_signal"),
                    pickBool(cvParams, {QStringLiteral("aux_signal")}, false));

    const QString id = m_workstation->applyConfigure(cfg, timeoutMs);
    if (!id.isEmpty()) {
        m_wsRawRequestById.insert(id, QString::fromStdString(req.ShortDebugString()));
        m_wsExpectedCvBySetReqId.insert(id, expected);
    }
    emit workstationTrace(tr("→ Apply CV configure id=%1 init=%2 final=%3 seg=%4")
                              .arg(id.left(8))
                              .arg(initE, 0, 'f', 3)
                              .arg(finalE, 0, 'f', 3)
                              .arg(qMax(1, segments)));
    return id;
}

QString EquipmentConnection::workstationApplyLsvConfig(const QVariantMap &lsvParams, int timeoutMs)
{
    if (!m_workstation)
        return {};

    QString error;
    if (!validateLsvParams(lsvParams, &error)) {
        emit workstationTrace(QStringLiteral("✗ %1").arg(error));
        return {};
    }

    Workstation::ConfigureMessage cfg;
    prepareConfigureForMode(&cfg, Workstation::MODE_LSV);

    const double initE = pickDouble(lsvParams, {QStringLiteral("init_e")}, 0.0);
    const double finalE = pickDouble(lsvParams, {QStringLiteral("final_e")}, 0.8);
    const double scanRate = pickDouble(lsvParams, {QStringLiteral("scan_rate")}, 0.05);
    const double sampleInterval = pickDouble(lsvParams, {QStringLiteral("sample_interval")}, 0.001);
    const int quietTime = pickInt(lsvParams, {QStringLiteral("quiet_time")}, 2);

    Workstation::Lsv *lsv = cfg.mutable_lsv();
    lsv->set_init_e(static_cast<float>(initE));
    lsv->set_final_e(static_cast<float>(finalE));
    lsv->set_scan_rate(static_cast<float>(scanRate));
    lsv->set_sample_interval(static_cast<float>(sampleInterval));
    lsv->set_quiet_time(static_cast<quint32>(quietTime));
    lsv->set_sensitivity(
        toSensitivity(pickString(lsvParams, {QStringLiteral("sensitivity"), QStringLiteral("current_range")},
                                 QStringLiteral("SENS_100UA_V"))));
    lsv->set_auto_sensitivity(pickBool(lsvParams, {QStringLiteral("auto_sensitivity")}, false));
    lsv->set_aux_signal(pickBool(lsvParams, {QStringLiteral("aux_signal")}, false));

    Workstation::Message req;
    req.set_type(Workstation::TypeSetConfigureRequest);
    *req.mutable_configure() = cfg;
    const QString id = m_workstation->applyConfigure(cfg, timeoutMs);
    if (!id.isEmpty())
        m_wsRawRequestById.insert(id, QString::fromStdString(req.ShortDebugString()));

    emit workstationTrace(tr("→ Apply LSV configure id=%1 init=%2 final=%3")
                              .arg(id.left(8))
                              .arg(initE, 0, 'f', 3)
                              .arg(finalE, 0, 'f', 3));
    return id;
}

QString EquipmentConnection::workstationApplyCaConfig(const QVariantMap &caParams, int timeoutMs)
{
    if (!m_workstation)
        return {};

    QString error;
    if (!validateCaParams(caParams, &error)) {
        emit workstationTrace(QStringLiteral("✗ %1").arg(error));
        return {};
    }

    Workstation::ConfigureMessage cfg;
    prepareConfigureForMode(&cfg, Workstation::MODE_CA);

    const double initE = pickDouble(caParams, {QStringLiteral("init_e")}, 0.0);
    const double highE = pickDouble(caParams, {QStringLiteral("high_e")}, 0.1);
    const double lowE = pickDouble(caParams, {QStringLiteral("low_e")}, -0.1);
    const double pulseWidth = pickDouble(caParams, {QStringLiteral("pulse_width")}, 0.1);
    const double sampleInterval = pickDouble(caParams, {QStringLiteral("sample_interval"), QStringLiteral("sample_itvl")},
                                             0.001);
    const int numOfSteps = pickInt(caParams, {QStringLiteral("num_of_steps")}, 1);
    const int quietTime = pickInt(caParams, {QStringLiteral("quiet_time")}, 2);

    Workstation::Ca *ca = cfg.mutable_ca();
    ca->set_init_e(static_cast<float>(initE));
    ca->set_high_e(static_cast<float>(highE));
    ca->set_low_e(static_cast<float>(lowE));
    ca->set_init_dir(toScanDir(pickString(caParams, {QStringLiteral("init_dir")}, QStringLiteral("POS"))));
    ca->set_num_of_steps(static_cast<quint32>(numOfSteps));
    ca->set_pulse_width(static_cast<float>(pulseWidth));
    ca->set_sample_interval(static_cast<float>(sampleInterval));
    ca->set_quiet_time(static_cast<quint32>(quietTime));
    ca->set_sensitivity(
        toSensitivity(pickString(caParams, {QStringLiteral("sensitivity"), QStringLiteral("current_range")},
                                 QStringLiteral("SENS_100UA_V"))));
    ca->set_aux_signal(pickBool(caParams, {QStringLiteral("aux_signal")}, false));

    Workstation::Message req;
    req.set_type(Workstation::TypeSetConfigureRequest);
    *req.mutable_configure() = cfg;
    const QString id = m_workstation->applyConfigure(cfg, timeoutMs);
    if (!id.isEmpty())
        m_wsRawRequestById.insert(id, QString::fromStdString(req.ShortDebugString()));

    emit workstationTrace(tr("→ Apply CA configure id=%1 init=%2 high=%3 low=%4 steps=%5")
                              .arg(id.left(8))
                              .arg(initE, 0, 'f', 3)
                              .arg(highE, 0, 'f', 3)
                              .arg(lowE, 0, 'f', 3)
                              .arg(numOfSteps));
    return id;
}

QString EquipmentConnection::workstationApplyItConfig(const QVariantMap &itParams, int timeoutMs)
{
    if (!m_workstation)
        return {};

    QString error;
    if (!validateItParams(itParams, &error)) {
        emit workstationTrace(QStringLiteral("✗ %1").arg(error));
        return {};
    }

    Workstation::ConfigureMessage cfg;
    prepareConfigureForMode(&cfg, Workstation::MODE_IT);

    const double initE = pickDouble(itParams, {QStringLiteral("init_e")}, 0.0);
    const double sampleInterval = pickDouble(itParams, {QStringLiteral("sample_interval"), QStringLiteral("sample_itvl")},
                                             0.1);
    const double runTime = pickDouble(itParams, {QStringLiteral("run_time")}, 60.0);
    const int quietTime = pickInt(itParams, {QStringLiteral("quiet_time")}, 2);
    const int scalesDuringRun = pickInt(itParams, {QStringLiteral("scales_during_run")}, 1);

    Workstation::It *it = cfg.mutable_it();
    it->set_init_e(static_cast<float>(initE));
    it->set_sample_interval(static_cast<float>(sampleInterval));
    it->set_run_time(static_cast<float>(runTime));
    it->set_quiet_time(static_cast<quint32>(quietTime));
    it->set_scales_during_run(static_cast<quint32>(scalesDuringRun));
    it->set_sensitivity(
        toSensitivity(pickString(itParams, {QStringLiteral("sensitivity"), QStringLiteral("current_range")},
                                 QStringLiteral("SENS_100UA_V"))));
    it->set_aux_signal(pickBool(itParams, {QStringLiteral("aux_signal")}, false));

    Workstation::Message req;
    req.set_type(Workstation::TypeSetConfigureRequest);
    *req.mutable_configure() = cfg;
    const QString id = m_workstation->applyConfigure(cfg, timeoutMs);
    if (!id.isEmpty())
        m_wsRawRequestById.insert(id, QString::fromStdString(req.ShortDebugString()));

    emit workstationTrace(tr("→ Apply IT configure id=%1 init=%2 run=%3s")
                              .arg(id.left(8))
                              .arg(initE, 0, 'f', 3)
                              .arg(runTime, 0, 'f', 3));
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
QString EquipmentConnection::workstationApplyCvConfig(const QVariantMap &, int)
{
    return {};
}
QString EquipmentConnection::workstationApplyLsvConfig(const QVariantMap &, int)
{
    return {};
}
QString EquipmentConnection::workstationApplyCaConfig(const QVariantMap &, int)
{
    return {};
}
QString EquipmentConnection::workstationApplyItConfig(const QVariantMap &, int)
{
    return {};
}
void EquipmentConnection::workstationStressStart(int, int) {}
void EquipmentConnection::workstationStressStop() {}

#endif

} // namespace Ms
