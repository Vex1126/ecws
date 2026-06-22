#include "shell/DaemonShutdownIpc.h"
#include "DaemonIdentityLoader.h"
#include <QDataStream>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>

#include "LoggerDll.h"

#ifdef Q_OS_WIN
#include <windows.h>
#endif

namespace {

/// Windows：当前前台进程（主界面）允许随后由其它进程 SetForegroundWindow，否则子进程窗口常留在主窗后面。
static void allowChildProcessTakeForeground()
{
#ifdef Q_OS_WIN
    AllowSetForegroundWindow(static_cast<DWORD>(-1)); // ASFW_ANY
#endif
}


// 与 ipc/MessageDef.h 中枚举数值一致（避免 qt-base 依赖 qt-daemon 头文件）
constexpr int kProcessPrimary = 3;
constexpr int kProcessDaemon = 1;
constexpr int kMsgControlCommand = 3;

bool sendControlCommand(const QJsonObject& payload)
{
    const QString socketName = DaemonIdentityLoader::loadFromAppDir().ipcServerName;
    QLocalSocket socket;
    socket.connectToServer(socketName);
    if (!socket.waitForConnected(3000)) {
        Logger_WarnM("system", "DaemonShutdownIpc", "connect failed: %s", qPrintable(socket.errorString()));
        return false;
    }

    QJsonObject obj;
    obj.insert(QStringLiteral("fromProcess"), kProcessPrimary);
    obj.insert(QStringLiteral("toProcess"), kProcessDaemon);
    obj.insert(QStringLiteral("messageType"), kMsgControlCommand);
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
    if (socket.state() != QLocalSocket::UnconnectedState)
        socket.waitForDisconnected(1000);
    return true;
}

} // namespace

DaemonShutdownIpc::DaemonShutdownIpc(QObject *parent)
    : QObject(parent)
{
}

bool DaemonShutdownIpc::requestFullShutdown()
{
    QJsonObject payload;
    payload.insert(QStringLiteral("command"), QStringLiteral("shutdown"));
    return sendControlCommand(payload);
}

bool DaemonShutdownIpc::showProcessManagerWindow()
{
    allowChildProcessTakeForeground();
    QJsonObject payload;
    payload.insert(QStringLiteral("command"), QStringLiteral("show_ui"));
    payload.insert(QStringLiteral("process"),
                   DaemonIdentityLoader::processNameForRole(QStringLiteral("daemon-self-master")));
    payload.insert(QStringLiteral("visible"), true);
    const bool ok = sendControlCommand(payload);
    Logger_InfoM("system", "qt-base", "showProcessManagerWindow sent ok=%d (transport only)", ok ? 1 : 0);
    return ok;
}

bool DaemonShutdownIpc::showDeviceConnectionWindow()
{
    allowChildProcessTakeForeground();
    QJsonObject payload;
    payload.insert(QStringLiteral("command"), QStringLiteral("show_ui"));
    payload.insert(QStringLiteral("process"), QStringLiteral("device-host"));
    payload.insert(QStringLiteral("visible"), true);
    const bool ok = sendControlCommand(payload);
    Logger_InfoM("system", "qt-base", "showDeviceConnectionWindow sent ok=%d (transport only)", ok ? 1 : 0);
    return ok;
}

bool DaemonShutdownIpc::showDataProcessWindow()
{
    allowChildProcessTakeForeground();
    QJsonObject payload;
    payload.insert(QStringLiteral("command"), QStringLiteral("show_ui"));
    payload.insert(QStringLiteral("process"), QStringLiteral("data-host"));
    payload.insert(QStringLiteral("visible"), true);
    const bool ok = sendControlCommand(payload);
    Logger_InfoM("system", "qt-base", "showDataProcessWindow sent ok=%d (transport only)", ok ? 1 : 0);
    return ok;
}
