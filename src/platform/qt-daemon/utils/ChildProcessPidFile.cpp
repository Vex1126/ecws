#include "ChildProcessPidFile.h"
#include <QStandardPaths>
#include <QFile>
#include <QTextStream>
#include <QDir>

QString ChildProcessPidFile::pidFilePath(const QString& processName)
{
    QString safeName = processName;
    safeName.replace(QStringLiteral("/"), QStringLiteral("_"));
    safeName.replace(QStringLiteral("\\"), QStringLiteral("_"));
    return QStandardPaths::writableLocation(QStandardPaths::TempLocation) + "/daemon-child-" + safeName + ".pid";
}

bool ChildProcessPidFile::writePid(const QString& processName, qint64 pid)
{
    QFile f(pidFilePath(processName));
    if (!f.open(QIODevice::WriteOnly | QIODevice::Text)) {
        return false;
    }
    QTextStream stream(&f);
    stream << pid;
    return true;
}

void ChildProcessPidFile::removePid(const QString& processName)
{
    QFile::remove(pidFilePath(processName));
}

qint64 ChildProcessPidFile::readPid(const QString& processName)
{
    QFile f(pidFilePath(processName));
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return 0;
    }
    QByteArray data = f.readAll().trimmed();
    bool ok;
    qint64 pid = data.toLongLong(&ok);
    return ok ? pid : 0;
}
