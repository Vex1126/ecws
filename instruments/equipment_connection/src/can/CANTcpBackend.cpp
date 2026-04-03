#include "CANTcpBackend.h"
#include "EquipmentDiagFile.h"
#include <QtNetwork/QAbstractSocket>
#include <QtNetwork/QHostAddress>
#include <QtNetwork/QNetworkInterface>
#include <QtNetwork/QNetworkProxy>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QJsonParseError>
#include <QtCore/QLoggingCategory>
#include <QtCore/QDateTime>
#include <QtCore/QMetaEnum>
#include <QtCore/QMetaObject>

Q_LOGGING_CATEGORY(eqTcp, "equipment.tcp")

namespace {
QString socketErrorTag(QAbstractSocket::SocketError e)
{
    const QMetaObject *mo = &QAbstractSocket::staticMetaObject;
    const int idx = mo->indexOfEnumerator("SocketError");
    if (idx < 0)
        return QStringLiteral("SocketError=%1").arg(static_cast<int>(e));
    const QMetaEnum me = mo->enumerator(idx);
    const char *key = me.valueToKey(static_cast<int>(e));
    if (!key)
        return QStringLiteral("SocketError=%1").arg(static_cast<int>(e));
    return QStringLiteral("%1(%2)").arg(QLatin1String(key)).arg(static_cast<int>(e));
}

QString buildNetworkDiagnostic(const QString &remoteHost, quint16 remotePort, const QTcpSocket *socket)
{
    QStringList parts;
    parts << QStringLiteral("target=%1:%2").arg(remoteHost).arg(remotePort);

    QHostAddress targetAddress;
    const bool numeric = targetAddress.setAddress(remoteHost);
    parts << QStringLiteral("targetMode=%1").arg(numeric ? QStringLiteral("numeric") : QStringLiteral("dns"));
    if (numeric)
        parts << QStringLiteral("targetIp=%1").arg(targetAddress.toString());

    if (socket) {
        parts << QStringLiteral("socketState=%1").arg(static_cast<int>(socket->state()));
        parts << QStringLiteral("local=%1:%2").arg(socket->localAddress().toString()).arg(socket->localPort());
    }

    QStringList ifaceSummaries;
    QStringList sameSubnetCandidates;
    const auto ifaces = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface &iface : ifaces) {
        const auto flags = iface.flags();
        const bool up = flags.testFlag(QNetworkInterface::IsUp);
        const bool running = flags.testFlag(QNetworkInterface::IsRunning);
        const bool loopback = flags.testFlag(QNetworkInterface::IsLoopBack);
        if (!up || !running || loopback)
            continue;

        for (const QNetworkAddressEntry &entry : iface.addressEntries()) {
            const QHostAddress ip = entry.ip();
            const QHostAddress mask = entry.netmask();
            if (ip.protocol() != QAbstractSocket::IPv4Protocol || mask.isNull())
                continue;

            ifaceSummaries << QStringLiteral("%1(%2/%3)")
                                  .arg(iface.humanReadableName(),
                                       ip.toString(),
                                       mask.toString());

            if (numeric && targetAddress.protocol() == QAbstractSocket::IPv4Protocol) {
                const quint32 ip4 = ip.toIPv4Address();
                const quint32 mask4 = mask.toIPv4Address();
                const quint32 target4 = targetAddress.toIPv4Address();
                if (((ip4 & mask4) == (target4 & mask4))) {
                    sameSubnetCandidates << QStringLiteral("%1[%2/%3]")
                                                .arg(iface.humanReadableName(),
                                                     ip.toString(),
                                                     mask.toString());
                }
            }
        }
    }

    parts << QStringLiteral("ifaces=%1")
                 .arg(ifaceSummaries.isEmpty() ? QStringLiteral("<none>") : ifaceSummaries.join(QStringLiteral(", ")));
    if (numeric) {
        parts << QStringLiteral("sameSubnet=%1")
                     .arg(sameSubnetCandidates.isEmpty() ? QStringLiteral("<none>") : sameSubnetCandidates.join(QStringLiteral(", ")));
    }
    return parts.join(QStringLiteral(" | "));
}
} // namespace

namespace Ms {

CANTcpBackend::CANTcpBackend(quint16 port, QObject *parent)
    : QObject(parent)
    , m_clientMode(false)
    , m_port(port)
{
    m_sendTimer = new QTimer(this);
    m_sendTimer->setInterval(10);
    connect(m_sendTimer, &QTimer::timeout, this, &CANTcpBackend::processSendQueue);
}

CANTcpBackend::CANTcpBackend(const QString &remoteHost, quint16 remotePort, QObject *parent)
    : QObject(parent)
    , m_clientMode(true)
    , m_remoteHost(remoteHost.trimmed())
    , m_port(remotePort)
{
    m_sendTimer = new QTimer(this);
    m_sendTimer->setInterval(10);
    connect(m_sendTimer, &QTimer::timeout, this, &CANTcpBackend::processSendQueue);
}

CANTcpBackend::~CANTcpBackend()
{
    abort();
}

bool CANTcpBackend::init()
{
    // 允许同一个后端对象在重新初始化时恢复工作
    m_aborted = false;

    if (m_clientMode) {
        if (m_remoteHost.isEmpty()) {
            emit logMessage("CAN-TCP", tr("客户端模式需要配置远程地址"), QString(), "Error");
            return false;
        }
        // 旧逻辑在 m_client 已存在时直接 return true，若此前握手失败，将永远无法再次 connectToHost。
        // 已连接 / 仍在 DNS 或握手则保持；否则销毁套接字并重建。
        if (m_client) {
            if (m_client->state() == QAbstractSocket::ConnectedState)
                return true;
            if (shouldSkipDuplicateInit())
                return true;
            m_client->deleteLater();
            m_client = nullptr;
        }
        m_client = new QTcpSocket(this);
        m_lastErrorText.clear();
        m_lastSocketErrorCode = -1;
        connect(m_client, &QTcpSocket::readyRead, this, &CANTcpBackend::onReadyRead);
        connect(m_client, &QTcpSocket::disconnected, this, &CANTcpBackend::onDisconnected);
        connect(m_client, &QAbstractSocket::errorOccurred, this, &CANTcpBackend::onError);
        connect(m_client, &QTcpSocket::connected, this, &CANTcpBackend::onClientConnected);
        m_readBuffer.clear();
        m_client->setProxy(QNetworkProxy::NoProxy);
        QHostAddress numericHost;
        const bool hostIsNumeric = numericHost.setAddress(m_remoteHost);
        if (hostIsNumeric)
            m_client->connectToHost(numericHost, m_port);
        else
            m_client->connectToHost(m_remoteHost, m_port);
        qCInfo(eqTcp).noquote() << QStringLiteral("TCP connectToHost target=%1:%2 mode=%3")
                                       .arg(m_remoteHost)
                                       .arg(m_port)
                                       .arg(hostIsNumeric ? QStringLiteral("numeric") : QStringLiteral("dns"));
        equipmentDiagAppend(QStringLiteral("CAN-TCP: connectToHost %1:%2 (NoProxy, %3)")
                                  .arg(m_remoteHost)
                                  .arg(m_port)
                                  .arg(hostIsNumeric ? QStringLiteral("numeric") : QStringLiteral("dns")));
        emit logMessage("CAN-TCP", tr("正在连接 %1:%2").arg(m_remoteHost).arg(m_port), "", "Info");
        return true;
    }

    if (m_server)
        return true;

    m_server = new QTcpServer(this);
    connect(m_server, &QTcpServer::newConnection, this, &CANTcpBackend::onNewConnection);

    if (!m_server->listen(QHostAddress::Any, m_port)) {
        emit logMessage("CAN-TCP", tr("启动监听失败"), m_server->errorString(), "Error");
        delete m_server;
        m_server = nullptr;
        return false;
    }

    emit logMessage("CAN-TCP", tr("监听端口 %1，等待 CAN 网关连接").arg(m_port), "", "Info");
    return true;
}

void CANTcpBackend::abort()
{
    if (m_aborted)
        return;
    m_aborted = true;

    if (m_sendTimer)
        m_sendTimer->stop();

    if (m_client) {
        // 非阻塞、只做状态切断：让 QObject 子对象的销毁流程接管资源，
        // 避免在 deleteLater/析构时序中出现悬空或内部状态不一致。
        m_client->disconnectFromHost();
        m_client = nullptr;
        emit connectionChanged(false);
    }

    if (m_server) {
        m_server->close();
        m_server = nullptr;
    }

    QMutexLocker lock(&m_sendMutex);
    m_sendQueue.clear();
    m_readBuffer.clear();
}

void CANTcpBackend::onClientConnected()
{
    if (!m_client || !m_clientMode)
        return;
    m_lastErrorText.clear();
    m_lastSocketErrorCode = -1;
    m_readBuffer.clear();
    qCInfo(eqTcp).noquote()
        << QStringLiteral("TCP connected local=%1:%2 peer=%3:%4")
               .arg(m_client->localAddress().toString())
               .arg(m_client->localPort())
               .arg(m_client->peerAddress().toString())
               .arg(m_client->peerPort());
    emit connectionChanged(true);
    equipmentDiagAppend(QStringLiteral("CAN-TCP: connected to %1:%2")
                            .arg(m_remoteHost)
                            .arg(m_port));
    emit logMessage("CAN-TCP", tr("已连接到设备"), QStringLiteral("%1:%2").arg(m_remoteHost).arg(m_port), "Info");
}

void CANTcpBackend::sendData(const QByteArray &data, uint32_t id)
{
    if (!isConnected())
        return;

    // Workstation 协议的封包（HDLC）起始/终止标志为 0x7E。
    // 在该 TCP 链路上 workstation 可能是原始 HDLC 字节流，不能再按 CANFrame 规则二次封装。
    if (!data.isEmpty() && static_cast<quint8>(data.front()) == 0x7E) {
        if (m_client)
            m_client->write(data);
        return;
    }

    CANFrame frame(data, false);
    frame.setFrameId(id);

    QMutexLocker lock(&m_sendMutex);
    m_sendQueue.enqueue(frame);

    if (!m_sendTimer->isActive())
        m_sendTimer->start();
}

bool CANTcpBackend::isConnected() const
{
    return m_client && m_client->state() == QAbstractSocket::ConnectedState;
}

bool CANTcpBackend::shouldSkipDuplicateInit() const
{
    if (m_clientMode) {
        if (!m_client)
            return false;
        switch (m_client->state()) {
        case QAbstractSocket::HostLookupState:
        case QAbstractSocket::ConnectingState:
            return true;
        default:
            return false;
        }
    }
    return m_server && m_server->isListening();
}

QString CANTcpBackend::connectionDiagnostic() const
{
    if (!m_clientMode) {
        if (m_server && m_server->isListening())
            return QStringLiteral("TCP 服务端已监听，等待 CAN 网关连入");
        return QStringLiteral("TCP 服务端未启动监听");
    }
    if (!m_client)
        return QStringLiteral("套接字未创建");
    if (m_client->state() == QAbstractSocket::ConnectedState)
        return {};
    // 必须先判断握手状态：若仍处 DNS/连接中，不得展示上一轮 onError 残留的 m_lastErrorText，
    // 否则会在 nc 已能通、Qt 异步尚未回调 connected 时误报 NetworkError。
    switch (m_client->state()) {
    case QAbstractSocket::HostLookupState:
    case QAbstractSocket::ConnectingState:
        return QStringLiteral("正在连接…");
    default:
        break;
    }
    const QAbstractSocket::SocketError se = m_client->error();
    const QString tag = (se != QAbstractSocket::UnknownSocketError) ? socketErrorTag(se) : QString();
    if (!m_lastErrorText.isEmpty())
        return tag.isEmpty() ? m_lastErrorText : QStringLiteral("%1 [%2]").arg(m_lastErrorText, tag);
    const QString es = m_client->errorString();
    if (se != QAbstractSocket::UnknownSocketError && !es.isEmpty())
        return tag.isEmpty() ? es : QStringLiteral("%1 [%2]").arg(es, tag);
    return QStringLiteral("socket state=%1").arg(static_cast<int>(m_client->state()));
}

void CANTcpBackend::onNewConnection()
{
    if (!m_server)
        return;

    while (m_server->hasPendingConnections()) {
        QTcpSocket *socket = m_server->nextPendingConnection();
        if (m_client) {
            socket->disconnectFromHost();
            socket->deleteLater();
            continue;
        }

        m_client = socket;
        connect(m_client, &QTcpSocket::readyRead, this, &CANTcpBackend::onReadyRead);
        connect(m_client, &QTcpSocket::disconnected, this, &CANTcpBackend::onDisconnected);
        connect(m_client, &QAbstractSocket::errorOccurred, this, &CANTcpBackend::onError);

        m_readBuffer.clear();
        emit connectionChanged(true);
        equipmentDiagAppend(
            QStringLiteral("CAN-TCP: client connected from %1").arg(m_client->peerAddress().toString()));
        emit logMessage("CAN-TCP", tr("CAN 网关已连接"), m_client->peerAddress().toString(), "Info");
    }
}

void CANTcpBackend::onReadyRead()
{
    if (!m_client)
        return;

    const QByteArray chunk = m_client->readAll();
    if (!chunk.isEmpty()) {
        emit rawBytesReceived(chunk);
        // 源头落盘：确认到底有没有字节进来、进来多少、以及前缀是什么（受控频率，避免刷屏）
        static qint64 lastRxDiagMs = 0;
        const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
        if (nowMs - lastRxDiagMs > 1000) {
            lastRxDiagMs = nowMs;
            equipmentDiagAppend(QStringLiteral("CANTcpBackend: RX chunk=%1 bytes, buffer(before)=%2, head(16)=%3")
                                    .arg(chunk.size())
                                    .arg(m_readBuffer.size())
                                    .arg(QString::fromLatin1(chunk.left(16).toHex())));
        }
    }
    m_readBuffer.append(chunk);
    processReceivedBuffer();
}

void CANTcpBackend::processReceivedBuffer()
{
    for (;;) {
        // JSON 遥测：0xFE 0xFE + uint32 大端长度 + UTF-8 JSON（对象须含 "ms"/"lc" 等）
        if (m_readBuffer.size() >= 6) {
            const auto *p = reinterpret_cast<const unsigned char *>(m_readBuffer.constData());
            if (p[0] == 0xFE && p[1] == 0xFE) {
                const quint32 len = (quint32(p[2]) << 24) | (quint32(p[3]) << 16) | (quint32(p[4]) << 8) | quint32(p[5]);
                if (len > 50 * 1024 * 1024) {
                    m_readBuffer.remove(0, 1);
                    continue;
                }
                if (m_readBuffer.size() < 6 + static_cast<int>(len))
                    return;
                const QByteArray jsonBytes = m_readBuffer.mid(6, static_cast<int>(len));
                m_readBuffer.remove(0, 6 + static_cast<int>(len));
                QJsonParseError err;
                const QJsonDocument doc = QJsonDocument::fromJson(jsonBytes, &err);
                if (err.error == QJsonParseError::NoError && doc.isObject()) {
                    const QJsonObject root = doc.object();
                    const int nMs = root.value(QStringLiteral("ms")).toObject().size();
                    const int nLc = root.value(QStringLiteral("lc")).toObject().size();
                    qCDebug(eqTcp) << "JSON telemetry" << jsonBytes.size() << "bytes"
                                   << "ms keys:" << nMs << "lc keys:" << nLc;
                    equipmentDiagAppend(QStringLiteral("CANTcpBackend: JSON ok, %1 bytes, ms keys %2, lc keys %3")
                                            .arg(jsonBytes.size())
                                            .arg(nMs)
                                            .arg(nLc));
                    emit telemetryJsonReceived(QString::fromUtf8(jsonBytes));
                } else {
                    qCWarning(eqTcp) << "JSON parse failed:" << err.errorString() << "at offset" << err.offset;
                    equipmentDiagAppend(QStringLiteral("CANTcpBackend: JSON parse FAILED: %1 offset %2")
                                            .arg(err.errorString())
                                            .arg(err.offset));
                    emit logMessage("CAN-TCP", tr("JSON 遥测解析失败"), err.errorString(), "Warning");
                }
                continue;
            }
        }
        if (m_readBuffer.size() < CANFrame::TTLength) {
            // 没凑够 CANFrame 长度时也要落一次盘，避免你“tail 完全没新信息”
            static qint64 lastWaitDiagMs = 0;
            const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
            if (nowMs - lastWaitDiagMs > 1000) {
                lastWaitDiagMs = nowMs;
                equipmentDiagAppend(QStringLiteral("CANTcpBackend: wait CANFrame TTLength=%1, buffer=%2, head(16)=%3")
                                        .arg(CANFrame::TTLength)
                                        .arg(m_readBuffer.size())
                                        .arg(QString::fromLatin1(m_readBuffer.left(16).toHex())));
            }
            return;
        }
        QByteArray frameData = m_readBuffer.left(CANFrame::TTLength);
        m_readBuffer.remove(0, CANFrame::TTLength);

        CANFrame frame;
        frame.setCanFrameDatas(frameData);
        const bool looksLikeHdlc = !frameData.isEmpty() && static_cast<quint8>(frameData.front()) == 0x7E;
        // 工作站协议的 HDLC 以 0x7E 作为分隔符；该 TCP 链路上收到的字节不一定符合 CANFrame 头格式。
        // 为了让上层 WorkstationProtocolClient 能拿到完整 HDLC 字节流，即使 CAN 校验失败也透传。
        if (frame.isValid() || looksLikeHdlc)
            emit frameReceived(frame);
        else
            emit logMessage("CAN-TCP", tr("收到非法帧"), QString::number(frameData.size()), "Warning");
    }
}

void CANTcpBackend::onDisconnected()
{
    if (m_client) {
        m_client->deleteLater();
        m_client = nullptr;
        emit connectionChanged(false);
        emit logMessage("CAN-TCP", m_clientMode ? tr("与设备连接已断开") : tr("CAN 网关已断开"), "", "Info");
    }
}

void CANTcpBackend::onError(QAbstractSocket::SocketError error)
{
    if (m_client) {
        m_lastSocketErrorCode = static_cast<int>(error);
        m_lastErrorText = m_client->errorString();
        qCWarning(eqTcp).noquote()
            << QStringLiteral("TCP connect error target=%1:%2 local=%3:%4 err=%5 msg=%6")
                   .arg(m_remoteHost)
                   .arg(m_port)
                   .arg(m_client->localAddress().toString())
                   .arg(m_client->localPort())
                   .arg(socketErrorTag(error))
                   .arg(m_lastErrorText);
        equipmentDiagAppend(QStringLiteral("CANTcpBackend: %1 — %2")
                                .arg(socketErrorTag(error))
                                .arg(m_lastErrorText));
        const QString netDiag = buildNetworkDiagnostic(m_remoteHost, m_port, m_client);
        qCWarning(eqTcp).noquote() << QStringLiteral("TCP network diagnostic: %1").arg(netDiag);
        equipmentDiagAppend(QStringLiteral("CANTcpBackend: network diagnostic: %1").arg(netDiag));
        emit logMessage("CAN-TCP", tr("连接错误"), m_lastErrorText, "Error");
    }
}

void CANTcpBackend::processSendQueue()
{
    if (!isConnected()) {
        m_sendTimer->stop();
        return;
    }

    CANFrame frame;
    {
        QMutexLocker lock(&m_sendMutex);
        if (m_sendQueue.isEmpty()) {
            m_sendTimer->stop();
            return;
        }
        frame = m_sendQueue.dequeue();
    }

    QByteArray data = frame.canFrameDatas();
    if (m_client->write(data) != data.size()) {
        emit logMessage("CAN-TCP", tr("发送失败"), m_client->errorString(), "Error");
    } else {
        emit frameSent(frame);
    }
}

} // namespace Ms
