/**
 * @file LoggerQtSink.cpp
 * @brief Qt qDebug/qInfo 等与 LoggerDll 对接
 */

#include "LoggerDll.h"
#include <QByteArray>
#include <QCoreApplication>
#include <QFile>
#include <QString>
#include <QtGlobal>

#include <cstdio>

LOGGERDLL_EXPORT int Logger_BootstrapFromAppDir(void)
{
    if (!QCoreApplication::instance())
        return LOGGER_ERR_INTERNAL;

    QString cfg = QCoreApplication::applicationDirPath() + QStringLiteral("/config/logger.conf");
    if (!QFile::exists(cfg))
        cfg = QCoreApplication::applicationDirPath() + QStringLiteral("/logger.conf");

    int r = LOGGER_OK;
    if (!QFile::exists(cfg))
        r = Logger_Init(nullptr);
    else {
        QByteArray utf8 = cfg.toUtf8();
        r = Logger_Init(utf8.constData());
    }
    if (r == LOGGER_ERR_ALREADY_INIT)
        return LOGGER_OK;
    return r;
}

static void loggerQtMessageHandler(QtMsgType type, const QMessageLogContext& context, const QString& msg)
{
    const char* uid = "qt";
    if (context.category && context.category[0] != '\0')
        uid = context.category;

    const char* mod = "Qt";
    if (context.category && context.category[0] != '\0')
        mod = context.category;

    QByteArray utf8 = msg.toUtf8();
    const char* text = utf8.constData();

    auto fallback = [text](const char* level) {
        fprintf(stderr, "[%s] %s\n", level, text);
        fflush(stderr);
    };

    switch (type) {
    case QtDebugMsg:
        if (Logger_DebugM(uid, mod, "%s", text) != LOGGER_OK)
            fallback("DEBUG");
        break;
    case QtInfoMsg:
        if (Logger_InfoM(uid, mod, "%s", text) != LOGGER_OK)
            fallback("INFO");
        break;
    case QtWarningMsg:
        if (Logger_WarnM(uid, mod, "%s", text) != LOGGER_OK)
            fallback("WARN");
        break;
    case QtCriticalMsg:
        if (Logger_ErrorM(uid, mod, "%s", text) != LOGGER_OK)
            fallback("CRITICAL");
        break;
    case QtFatalMsg:
        Logger_FatalM(uid, mod, "%s", text);
        fallback("FATAL");
        break;
    default:
        break;
    }
}

LOGGERDLL_EXPORT void Logger_InstallQtMessageHandler(void)
{
    qInstallMessageHandler(loggerQtMessageHandler);
}
