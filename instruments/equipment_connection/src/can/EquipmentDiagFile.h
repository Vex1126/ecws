#pragma once

#include <QtCore/QCoreApplication>
#include <QtCore/QDateTime>
#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QString>
#include <QtCore/QTextStream>

/**
 * detached 子进程无控制台时，qDebug/qInfo 往往不可见；写入本机临时目录便于对照 daemon 日志中的 PID。
 * 路径：%TEMP%\\ms_equipment_connection_<PID>.log（Windows）或 $TMPDIR/ms_equipment_connection_<PID>.log
 */
inline void equipmentDiagAppend(const QString &line)
{
    const QString path = QDir::tempPath() + QStringLiteral("/ms_equipment_connection_%1.log")
        .arg(QCoreApplication::applicationPid());
    QFile f(path);
    if (!f.open(QIODevice::Append | QIODevice::Text))
        return;
    QTextStream ts(&f);
    ts << QDateTime::currentDateTime().toString(Qt::ISODateWithMs) << ' ' << line << '\n';
}
