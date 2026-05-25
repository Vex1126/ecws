#pragma once

#include "EquipmentPluginLoader.h"
#include "EquipmentModuleModel.h"
#include "TelemetryCatalog.h"
#include "architecture/IProtocolCodec.h"
#include "can/CANFrame.h"
#include <QtCore/QByteArray>
#include <QtCore/QHash>
#include <QtCore/QJsonObject>
#include <QtCore/QObject>
#include <QtCore/QQueue>
#include <QtCore/QTimer>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <memory>

#include <QtCore/QString>

#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
#include "workstation_.pb.h"
namespace Ms {
class WorkstationService;
}
#endif

namespace Ms {

class EcDeviceDatabase;

/**
 * @brief 设备联通入口（含 QML 设备列表与详情）
 */
class EquipmentConnection : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool canConnected READ canConnected NOTIFY canConnectedChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)
    Q_PROPERTY(QString canLiveStatusLine READ canLiveStatusLine NOTIFY canLiveStatusLineChanged)
    Q_PROPERTY(EquipmentModuleModel *deviceModel READ deviceModel CONSTANT)
    /// 是否显示设备列表等界面，默认 true；可由主程序或 QML 在 init 前设置为 false，仅后台加载
    Q_PROPERTY(bool showPage READ showPage WRITE setShowPage NOTIFY showPageChanged)
    /// 开机自检状态：idle / running / passed / failed
    Q_PROPERTY(QString postState READ postState NOTIFY postStateChanged)
    Q_PROPERTY(bool postRunning READ postRunning NOTIFY postStateChanged)
    /// 自检报告（多行文本）
    Q_PROPERTY(QString postReport READ postReport NOTIFY postReportChanged)
    /// 是否编译进 Workstation 协议栈（protobuf），用于显示联调面板
    Q_PROPERTY(bool workstationSupported READ workstationSupported CONSTANT)

public:
    explicit EquipmentConnection(QObject *parent = nullptr);
    ~EquipmentConnection() override;

    bool showPage() const { return m_showPage; }
    void setShowPage(bool show);

    /// 从配置文件初始化 CAN 并加载子插件（不改变 showPage）
    Q_INVOKABLE bool init(const QString &configPath = QString());

    /// 初始化并一次设定是否显示界面，showPage 缺省为 true
    Q_INVOKABLE bool init(const QString &configPath, bool showPage);

    Q_INVOKABLE void shutdown();

    /// 执行开机自检：CAN 链路 + 各已加载插件的 powerOnSelfTest()
    Q_INVOKABLE void runPowerOnSelfTest();

    /// 当前某插件的 liveStatus 摘要（与列表/详情一致），供 QML 在遥测刷新时重新绑定
    Q_INVOKABLE QString pluginLiveStatus(const QString &pluginId) const;

    /// 详情表格：参数清单 + 当前值（来自 JSON 遥测与 CAN 解析）
    Q_INVOKABLE QVariantList msTelemetryRows() const;
    Q_INVOKABLE QVariantList lcTelemetryRows() const;
    /// 架构主路径占位：命令入口 -> codec -> transport（暂不接真实业务命令）
    Q_INVOKABLE bool sendCommand(const QByteArray &commandPayload, int frameId = 0);

    bool workstationSupported() const;

    /// 下位机联调：附着共享 transport、断线、重连（清单 C）
    Q_INVOKABLE void workstationAttachSession();
    Q_INVOKABLE void workstationDisconnectTransport();
    Q_INVOKABLE bool workstationReconnectTransport();

    /// 清单 D：业务请求（异步完成，结果见 workstationTrace / requestFinished 可扩展）
    Q_INVOKABLE QString workstationRequestVersion(int timeoutMs = 3000);
    Q_INVOKABLE QString workstationStart(int timeoutMs = 3000);
    Q_INVOKABLE QString workstationPause(int timeoutMs = 3000);
    Q_INVOKABLE QString workstationStop(int timeoutMs = 3000);
    Q_INVOKABLE QString workstationRunCommand(const QString &command, int timeoutMs = 5000);
    Q_INVOKABLE QString workstationReadData(int start, int length, int timeoutMs = 3000);
    Q_INVOKABLE QString workstationGetConfigure(int timeoutMs = 3000);
    /// 直接下发 CV 配置（参数键推荐来自 method_management.generateMethodParams 的 values）
    Q_INVOKABLE QString workstationApplyCvConfig(const QVariantMap &cvParams, int timeoutMs = 3000);
    /// 高频模式便捷接口：LSV/CA/IT（含参数校验与统一错误输出）
    Q_INVOKABLE QString workstationApplyLsvConfig(const QVariantMap &lsvParams, int timeoutMs = 3000);
    Q_INVOKABLE QString workstationApplyCaConfig(const QVariantMap &caParams, int timeoutMs = 3000);
    Q_INVOKABLE QString workstationApplyItConfig(const QVariantMap &itParams, int timeoutMs = 3000);

    /// 长时间稳定性：周期性 requestVersion；iterations≤0 表示直到 workstationStressStop()
    Q_INVOKABLE void workstationStressStart(int intervalMs = 2000, int iterations = 0);
    Q_INVOKABLE void workstationStressStop();

    QString postState() const { return m_postState; }
    bool postRunning() const { return m_postState == QStringLiteral("running"); }
    QString postReport() const { return m_postReport; }

    EquipmentPluginLoader *loader() const { return m_loader; }
    CANManager *canManager() const;
    EquipmentModuleModel *deviceModel() const { return m_deviceModel; }

    bool canConnected() const;
    QString lastError() const;
    QString canLiveStatusLine() const;

signals:
    void canConnectedChanged();
    void lastErrorChanged();
    void canLiveStatusLineChanged();
    /// CAN 连接/流量或收到帧后发出，便于 QML 刷新设备列表与详情中的遥测
    void deviceTelemetryChanged();
    /// ms/lc 全量参数表数据更新（JSON 或 CAN 补充）
    void telemetryTableChanged();
    void showPageChanged();
    void postStateChanged();
    void postReportChanged();
    /// 自检开始（可用于 UI 清空/显示进度）
    void postStarted();
    /// 单步结束：pluginId 为 can 表示 CAN 链路；其余为插件 ID
    void postStepFinished(const QString &pluginId, bool ok, const QString &detail);
    /// 全部结束，allPassed 为是否均通过
    void postFinished(bool allPassed);
    /// 协议链路占位输出：transport 回流经 codec.feed() 后发出
    void protocolPayloadDecoded(const QByteArray &payload);
    /// Workstation 联调日志（一行一条，含异步结果）
    void workstationTrace(const QString &line);

public slots:
    /// public：供 QObject::connect(PMF) 可靠绑定 JSON 遥测（private 槽在部分环境下 connect 会失败）
    void onTelemetryJsonString(const QString &jsonUtf8);

private slots:
    void onTransportReadyRead(const QByteArray &rawPayload);
    void onCanFrameForTelemetry(const CANFrame &frame);
#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    void onWorkstationRequestFinished(const QString &id, bool ok, const QString &msg);
    void onWorkstationVersionReceived(const Workstation::VersionResponseMessage &v);
    void onWorkstationLogReceived(int level, const QString &msg);
    void onWorkstationDataReceived(const Workstation::DataResponse &d);
    void onWorkstationCommandResponseReceived(const QString &r);
    void onWorkstationStatusUpdated(const Workstation::StatusResponseMessage &s);
#endif

private:
    void updateConnectionState();
    bool doInit(const QString &configPath);
    bool initEcDeviceDatabase();
    void mergeJsonTelemetry(const QJsonObject &root);
    void applyCanFrameToTelemetry(const CANFrame &frame);

    EquipmentPluginLoader *m_loader = nullptr;
    EquipmentModuleModel *m_deviceModel = nullptr;
    bool m_showPage = true;
    QString m_postState = QStringLiteral("idle");
    QString m_postReport;

    TelemetryCatalog m_catalog;
    QJsonObject m_msTelemetryValues;
    QJsonObject m_lcTelemetryValues;
    std::unique_ptr<IProtocolCodec> m_protocolCodec;
    std::unique_ptr<EcDeviceDatabase> m_ecDeviceDb;

#if defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    std::unique_ptr<WorkstationService> m_workstation;
    QTimer m_wsStressTimer;
    int m_wsStressRemaining = 0;
    QHash<QString, QString> m_wsRawRequestById;
    QHash<QString, QVariantMap> m_wsExpectedCvBySetReqId;
    QHash<QString, QString> m_wsSetReqIdByGetReqId;
    QQueue<QString> m_wsAwaitingConfigureSetReqIds;
    void setupWorkstationSession();
    void teardownWorkstationSession();
    void bindWorkstationSignals(WorkstationService *ws);
    void emitWorkstationSessionTraceAfterOpen();
    void onWorkstationConfigureReceived(const Workstation::ConfigureMessage &cfg);
#endif
};

} // namespace Ms
