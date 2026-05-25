#include "WorkstationService.h"

#include <QtCore/QLoggingCategory>
#include <QtCore/QDateTime>

Q_LOGGING_CATEGORY(ecWsService, "ec.workstation.service")

namespace Ms {

WorkstationService::WorkstationService(QObject *parent)
    : QObject(parent)
{
    m_timeoutTimer.setSingleShot(true);
    connect(&m_timeoutTimer, &QTimer::timeout, this, [this] {
        if (!m_hasInflight)
            return;
        completeCurrent(false, QStringLiteral("Timeout"));
    });
}

void WorkstationService::setTransport(ITransport *transport)
{
    if (m_transport == transport)
        return;
    if (m_transport)
        disconnect(m_transport, nullptr, this, nullptr);
    m_transport = transport;
    if (!m_transport)
        return;

    connect(m_transport, &ITransport::readyRead, this, &WorkstationService::onIncomingBytes, Qt::UniqueConnection);
    connect(m_transport, &ITransport::stateChanged, this, &WorkstationService::onTransportStateChanged,
            Qt::UniqueConnection);
}

bool WorkstationService::openSession()
{
    if (!m_transport)
        return false;
    // 与 EquipmentPluginLoader 共用 transport：已 TCP 连接则勿再次 init
    if (m_transport->isOpen())
        return true;
    // initCAN 后 TCP 可能仍在异步握手，isOpen() 为 false；若此时再 open() 会 dispose 掉正在连接的 socket
    if (m_transport->hasPendingOpen())
        return true;
    return m_transport->open();
}

void WorkstationService::closeSession()
{
    if (!m_transport)
        return;
    m_timeoutTimer.stop();
    m_queue.clear();
    m_hasInflight = false;
    m_transport->close();
}

void WorkstationService::detachTransport()
{
    m_timeoutTimer.stop();
    m_queue.clear();
    m_hasInflight = false;
    if (m_transport) {
        disconnect(m_transport, nullptr, this, nullptr);
        m_transport = nullptr;
    }
}

bool WorkstationService::isSessionOpen() const
{
    return m_transport && m_transport->isOpen();
}

QString WorkstationService::requestVersion(int timeoutMs)
{
    Workstation::Message req = m_protocol.makeSimpleRequest(Workstation::TypeVersionRequest);
    return enqueueRequest(req, {Workstation::TypeVersionResponse}, timeoutMs, false);
}

QString WorkstationService::start(int timeoutMs)
{
    Workstation::Message req = m_protocol.makeSimpleRequest(Workstation::TypeStartRequest);
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

QString WorkstationService::pause(int timeoutMs)
{
    Workstation::Message req = m_protocol.makeSimpleRequest(Workstation::TypePauseRequest);
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

QString WorkstationService::stop(int timeoutMs)
{
    Workstation::Message req = m_protocol.makeSimpleRequest(Workstation::TypeStopRequest);
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

QString WorkstationService::runCommand(const QString &command, int timeoutMs)
{
    Workstation::Message req = m_protocol.makeCommandRequest(command);
    return enqueueRequest(req, {Workstation::TypeCommandResponse, Workstation::TypeResponse}, timeoutMs, false);
}

QString WorkstationService::readData(int start, int length, int timeoutMs)
{
    Workstation::Message req = m_protocol.makeDataRequest(start, length);
    return enqueueRequest(req, {Workstation::TypeDataResponse}, timeoutMs, false);
}

QString WorkstationService::getConfigure(int timeoutMs)
{
    Workstation::Message req = m_protocol.makeSimpleRequest(Workstation::TypeGetConfigureRequest);
    return enqueueRequest(req, {Workstation::TypeGetConfigureResponse}, timeoutMs, false);
}

QString WorkstationService::setDhcp(int dhcp, int timeoutMs)
{
    Workstation::Message req;
    req.set_type(Workstation::TypeSetDhcp);
    req.mutable_setdhcprequest()->set_dhcp(dhcp);
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

QString WorkstationService::setEthernet(const QString &hostname, const QString &ipaddr, const QString &submask,
                                        const QString &gateway, int timeoutMs)
{
    Workstation::Message req;
    req.set_type(Workstation::TypeConfigEthernet);
    req.mutable_setethernetrequest()->set_hostname(hostname.toStdString());
    req.mutable_setethernetrequest()->set_ipaddr(ipaddr.toStdString());
    req.mutable_setethernetrequest()->set_submask(submask.toStdString());
    req.mutable_setethernetrequest()->set_gateway(gateway.toStdString());
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

QString WorkstationService::reset(bool toBootloader, int timeoutMs)
{
    Workstation::Message req;
    req.set_type(Workstation::TypeResetRequest);
    req.mutable_resetrequest()->set_type(toBootloader ? Workstation::ResetTypeBootloader
                                                      : Workstation::ResetTypeApplication);
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, false);
}

QString WorkstationService::erase(quint32 startAddr, quint32 length, int timeoutMs)
{
    Workstation::Message req;
    req.set_type(Workstation::TypeEraseRequest);
    req.mutable_eraserequest()->set_start(startAddr);
    req.mutable_eraserequest()->set_length(length);
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

QString WorkstationService::programLine(const QString &hexLine, int timeoutMs)
{
    Workstation::Message req;
    req.set_type(Workstation::TypeHexRequest);
    req.mutable_hexrequest()->set_hex(hexLine.toStdString());
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

QString WorkstationService::applyConfigure(const Workstation::ConfigureMessage &configure, int timeoutMs)
{
    Workstation::Message req;
    req.set_type(Workstation::TypeSetConfigureRequest);
    *req.mutable_configure() = configure;
    return enqueueRequest(req, {Workstation::TypeResponse}, timeoutMs, true);
}

void WorkstationService::setLinkTakeoverEnabled(bool enabled)
{
    m_linkTakeoverEnabled = enabled;
}

void WorkstationService::setLinkIdentityAddress(const QString &address)
{
    m_linkIdentityAddress = address;
}

void WorkstationService::sendLinkConnectRequest(const QString &activeHostAddress)
{
    if (!m_transport || !m_transport->isOpen())
        return;

    Workstation::Message req;
    req.set_type(Workstation::LinkConnectRequest);
    req.mutable_ipaddress()->set_address(activeHostAddress.toStdString());

    const QByteArray packet = m_protocol.packMessage(req);
    if (packet.isEmpty()) {
        emit logReceived(2, QStringLiteral("LinkConnectRequest: 打包失败"));
        return;
    }
    m_transport->write(packet);
    emit logReceived(1, QStringLiteral("→ LinkConnectRequest 目标=%1").arg(activeHostAddress));
}

QString WorkstationService::enqueueRequest(const Workstation::Message &message,
                                          const QList<Workstation::MessageType> &expectedTypes, int timeoutMs,
                                          bool waitUntilCompleted)
{
    PendingRequest pending;
    pending.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    pending.request = message;
    pending.expectedTypes = expectedTypes;
    pending.timeoutMs = timeoutMs;
    pending.waitUntilCompleted = waitUntilCompleted;
    m_queue.enqueue(pending);
    trySendNext();
    return pending.id;
}

void WorkstationService::trySendNext()
{
    if (m_hasInflight || m_queue.isEmpty())
        return;
    // 未建立 TCP 会话时不要直接清空请求队列；等待 transport 连接成功后再发送。
    if (!m_transport || !m_transport->isOpen())
        return;

    m_current = m_queue.dequeue();
    m_hasInflight = true;
    m_current.acceptedSeen = false;
    m_current.acceptedOsTick = -1;

    const QByteArray packet = m_protocol.packMessage(m_current.request);
    if (packet.isEmpty()) {
        completeCurrent(false, QStringLiteral("Pack message failed"));
        return;
    }
    m_transport->write(packet);
    m_timeoutTimer.start(qMax(100, m_current.timeoutMs));
}

void WorkstationService::completeCurrent(bool success, const QString &message)
{
    if (!m_hasInflight)
        return;
    const QString id = m_current.id;
    m_timeoutTimer.stop();
    m_hasInflight = false;
    emit requestFinished(id, success, message);
    trySendNext();
}

void WorkstationService::onIncomingBytes(const QByteArray &bytes)
{
    QString err;
    const auto messages = m_protocol.feed(bytes, &err);
    if (!err.isEmpty())
        qCWarning(ecWsService) << "Decode warning:" << err;

    // 调试用：界面上需要知道到底“有没有解码出 protobuf message”
    // 受控频率输出，避免 high-rate TCP/CAN 压测刷屏。
    static qint64 lastNoMsgLogMs = 0;
    const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();

    if (!messages.isEmpty()) {
        // 只打印最多前 3 个 message 的类型，避免 payload 太长
        QStringList types;
        for (int i = 0; i < messages.size() && i < 3; ++i)
            types << QString::number(static_cast<int>(messages[i].type()));

        emit logReceived(1, QStringLiteral("[WS RX] decoded=%1 types(first)=%2")
                                 .arg(messages.size())
                                 .arg(types.join(",")));
    } else if (err.isEmpty() && (nowMs - lastNoMsgLogMs) > 1000) {
        lastNoMsgLogMs = nowMs;
        int hbCount = 0;
        for (const char c : bytes) {
            if (static_cast<quint8>(c) == 0x7E)
                ++hbCount;
        }
        emit logReceived(1, QStringLiteral("[WS RX bytes] %1 bytes, 0x7E count=%2 (no complete HDLC frame)")
                                 .arg(bytes.size())
                                 .arg(hbCount));
    }
    for (const auto &msg : messages)
        dispatchIncomingMessage(msg);
}

void WorkstationService::onTransportStateChanged(bool opened)
{
    emit sessionStateChanged(opened);
    if (opened)
        trySendNext();
}

void WorkstationService::dispatchIncomingMessage(const Workstation::Message &message)
{
    switch (message.type()) {
    case Workstation::TypeStatus:
        emit statusUpdated(message.statusresponse());
        break;
    case Workstation::TypeVersionResponse:
        emit versionReceived(message.versionresponse());
        break;
    case Workstation::TypeCommandResponse:
        emit commandResponseReceived(QString::fromStdString(message.commandresponse().response()));
        break;
    case Workstation::TypeLogResponse:
        emit logReceived(static_cast<int>(message.logmessage().level()),
                         QString::fromStdString(message.logmessage().message()));
        break;
    case Workstation::LinkHeartBeat: {
        // 心跳包 protobuf payload 未显式建模；这里用 ShortDebugString 兜底打印，便于定位“到底收到了什么”。
        // 通过 logReceived 进入 MainView.qml 的 wsLogText，复用现有心跳统计逻辑。
        emit logReceived(1, QStringLiteral("心跳(LinkHeartBeat): %1")
                                 .arg(QString::fromStdString(message.ShortDebugString())));
        break;
    }
    case Workstation::LinkHostResponse: {
        // 对齐 Workstation.py：若当前主控地址与本地 identity 不同且允许抢占，则向该地址发 LinkConnectRequest。
        if (!message.has_ipaddress())
            break;
        const QString activeHost = QString::fromStdString(message.ipaddress().address());
        emit logReceived(1, QStringLiteral("LinkHostResponse: active=%1 identity=%2")
                                 .arg(activeHost, m_linkIdentityAddress));
        if (!m_linkTakeoverEnabled)
            break;
        if (activeHost == m_linkIdentityAddress)
            break;
        sendLinkConnectRequest(activeHost);
        break;
    }
    case Workstation::TypeDataResponse:
        emit dataReceived(message.dataresponse());
        break;
    case Workstation::TypeGetConfigureResponse:
        // 完整解码结果（type + configure 等 oneof 字段），便于对照下位机回读
        emit logReceived(1, QStringLiteral("TypeGetConfigureResponse(full): %1")
                                 .arg(QString::fromStdString(message.ShortDebugString())));
        emit configureReceived(message.configure());
        break;
    default:
        break;
    }

    if (!m_hasInflight)
        return;
    if (!m_current.expectedTypes.contains(message.type()))
        return;

    if (message.type() == Workstation::TypeResponse) {
        const int code = message.response().code();
        const QString codeText = explainResponseCode(code);
        if (!m_current.waitUntilCompleted) {
            completeCurrent(code >= 0, codeText);
            return;
        }

        if (code == Workstation::Accepted) {
            m_current.acceptedSeen = true;
            m_current.acceptedOsTick = message.response().os_tick();
            return;
        }
        if (code == Workstation::Completed) {
            if (!m_current.acceptedSeen || m_current.acceptedOsTick < 0 ||
                message.response().os_tick() == m_current.acceptedOsTick) {
                completeCurrent(true, codeText);
            }
            return;
        }
        completeCurrent(false, codeText);
        return;
    }

    completeCurrent(true, QStringLiteral("OK"));
}

QString WorkstationService::explainResponseCode(int code) const
{
    switch (code) {
    case Workstation::Accepted:
        return QStringLiteral("Accepted");
    case Workstation::Completed:
        return QStringLiteral("Completed");
    case Workstation::UnknownCommand:
        return QStringLiteral("Unknown command");
    case Workstation::EepromFailed:
        return QStringLiteral("EEPROM failed");
    case Workstation::EraseFailed:
        return QStringLiteral("Erase failed");
    case Workstation::ProgramFailed:
        return QStringLiteral("Program failed");
    case Workstation::InvalidChecksum:
        return QStringLiteral("Checksum failure");
    case Workstation::CannotDecodeString:
        return QStringLiteral("Cannot decode string");
    case Workstation::InvalidHostname:
        return QStringLiteral("Invalid hostname");
    case Workstation::InvalidIpAddress:
        return QStringLiteral("Invalid IP address");
    case Workstation::InvalidSubmask:
        return QStringLiteral("Invalid subnet mask");
    case Workstation::InvalidGateway:
        return QStringLiteral("Invalid gateway");
    case Workstation::CannotStartAnalysis:
        return QStringLiteral("Cannot start analysis");
    case Workstation::CannotStopAnalysis:
        return QStringLiteral("Cannot stop analysis");
    case Workstation::CannotPauseAnalysis:
        return QStringLiteral("Cannot pause analysis");
    case Workstation::CannotResumeAnalysis:
        return QStringLiteral("Cannot resume analysis");
    case Workstation::CannotConfigAnalysis:
        return QStringLiteral("Cannot configure analysis");
    default:
        return QStringLiteral("Unknown");
    }
}

} // namespace Ms
