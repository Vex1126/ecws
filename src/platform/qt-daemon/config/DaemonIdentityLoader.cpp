#include "DaemonIdentityLoader.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

DaemonIdentity DaemonIdentityLoader::defaults()
{
    DaemonIdentity id;
    id.executableBasename = QStringLiteral("ecws-daemon");
    id.lockFileBasename = QStringLiteral("ecws_daemon.lock");
    id.ipcServerName = QStringLiteral("ecws_daemon");
    return id;
}

static QString defaultDaemonConfigDir()
{
    if (!QCoreApplication::instance())
        return QString();
    return QCoreApplication::applicationDirPath() + QStringLiteral("/config/daemon");
}

static void applyIdentityJson(const QJsonObject& o, DaemonIdentity& id)
{
    const QString exe = o.value(QStringLiteral("executableBasename")).toString();
    const QString lock = o.value(QStringLiteral("lockFileBasename")).toString();
    const QString ipc = o.value(QStringLiteral("ipcServerName")).toString();
    if (!exe.isEmpty())
        id.executableBasename = exe;
    if (!lock.isEmpty())
        id.lockFileBasename = lock;
    if (!ipc.isEmpty())
        id.ipcServerName = ipc;
}

static void mergeBrandDaemonOverride(DaemonIdentity& id)
{
    const QString brandPath = QCoreApplication::applicationDirPath()
                                + QStringLiteral("/config/brand-config.json");
    QFile f(brandPath);
    if (!f.open(QIODevice::ReadOnly))
        return;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject())
        return;
    const QJsonObject daemon = doc.object().value(QStringLiteral("daemon")).toObject();
    if (daemon.isEmpty())
        return;
    applyIdentityJson(daemon, id);
}

DaemonIdentity DaemonIdentityLoader::load(const QString& configDir)
{
    DaemonIdentity id = defaults();

    QString dir = configDir;
    if (dir.isEmpty()) {
        if (QCoreApplication::instance())
            dir = defaultDaemonConfigDir();
    }
    if (!dir.isEmpty()) {
        const QString path = QDir::cleanPath(dir) + QStringLiteral("/supervisor.json");
        QFile f(path);
        if (f.open(QIODevice::ReadOnly)) {
            const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
            f.close();
            if (doc.isObject()) {
                applyIdentityJson(doc.object().value(QStringLiteral("identity")).toObject(), id);
            }
        }
    }

    if (QCoreApplication::instance())
        mergeBrandDaemonOverride(id);

    return id;
}

DaemonIdentity DaemonIdentityLoader::loadFromAppDir()
{
    return load(QString());
}

QString DaemonIdentityLoader::processNameForRole(const QString& processRole, const QString& configDir)
{
    if (processRole.isEmpty())
        return QString();

    auto defaultForRole = [](const QString& role) -> QString {
        if (role == QStringLiteral("daemon-self-master"))
            return QStringLiteral("ecws-master");
        if (role == QStringLiteral("daemon-self-slave"))
            return QStringLiteral("ecws-slave");
        return QString();
    };

    QString dir = configDir;
    if (dir.isEmpty()) {
        if (QCoreApplication::instance())
            dir = defaultDaemonConfigDir();
    }
    if (!dir.isEmpty()) {
        const QString path = QDir::cleanPath(dir) + QStringLiteral("/processes.json");
        QFile f(path);
        if (f.open(QIODevice::ReadOnly)) {
            const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
            f.close();
            if (doc.isObject()) {
                const QJsonArray processes = doc.object().value(QStringLiteral("processes")).toArray();
                for (const QJsonValue& value : processes) {
                    const QJsonObject obj = value.toObject();
                    if (obj.value(QStringLiteral("processRole")).toString() == processRole) {
                        const QString name = obj.value(QStringLiteral("name")).toString();
                        if (!name.isEmpty())
                            return name;
                    }
                }
            }
        }
    }

    return defaultForRole(processRole);
}
