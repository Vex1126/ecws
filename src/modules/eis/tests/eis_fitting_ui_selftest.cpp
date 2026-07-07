/**
 * Loads EisWorkspacePage with EC_EIS_AUTOTEST=1: fitting-tab circuit preview, then performFit.
 * QML exits 0 after AUTOTEST_CIRCUIT_OK + AUTOTEST_PASS.
 */
#include <QtCore/QCoreApplication>
#include <QtCore/QDebug>
#include <QtCore/QLoggingCategory>
#include <QtCore/QDir>
#include <QtCore/QPluginLoader>
#include <QtCore/QTimer>
#include <QtGui/QGuiApplication>
#include <QQuickStyle>
#include <QQmlApplicationEngine>

#include <cstdio>

static void autotestMessageHandler(QtMsgType type, const QMessageLogContext &ctx, const QString &msg)
{
    Q_UNUSED(type);
    Q_UNUSED(ctx);
    const QByteArray local = msg.toLocal8Bit();
    std::fprintf(stderr, "%s\n", local.constData());
    std::fflush(stderr);
}

int main(int argc, char *argv[])
{
    qputenv("EC_EIS_AUTOTEST", "1");
    qInstallMessageHandler(autotestMessageHandler);

    QGuiApplication app(argc, argv);
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    QQmlApplicationEngine engine;

    const QString binDir = QCoreApplication::applicationDirPath();
    engine.addImportPath(QDir(binDir).filePath(QStringLiteral("stubs")));
    engine.addImportPath(binDir);

    const QString pluginPath = QDir(binDir).filePath(QStringLiteral("ec/EIS/eisplugin.dll"));
    QPluginLoader pluginLoader(pluginPath);
    if (!pluginLoader.load()) {
        qWarning().noquote() << "[eis.autotest] failed to load" << pluginPath << pluginLoader.errorString();
        return 2;
    }

    QTimer::singleShot(30000, &app, []() {
        qWarning().noquote() << "[eis.autotest] AUTOTEST_FAIL timeout";
        QCoreApplication::exit(1);
    });

    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreated, &app,
        [](QObject *obj, const QUrl &url) {
            if (!obj)
                qWarning().noquote() << "[eis.autotest] objectCreated failed:" << url.toString();
        },
        Qt::QueuedConnection);

    engine.loadFromModule("ec.EIS", "EisWorkspacePage");
    if (engine.rootObjects().isEmpty()) {
        qWarning().noquote() << "[eis.autotest] failed to load EisWorkspacePage";
        return 2;
    }

    qInfo().noquote() << "[eis.autotest] EisWorkspacePage loaded, waiting for perform-fit";
    return app.exec();
}
