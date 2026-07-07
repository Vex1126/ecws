/**
 * QML integration: EisWorkspacePage fitting tab + [R([RC])] circuit preview (Container).
 * EC_EIS_INTEGRATION_TEST=1 — no perform-fit, no autotest stub layout.
 */
#include <QtCore/QCoreApplication>
#include <QtCore/QDebug>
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
    qputenv("EC_EIS_INTEGRATION_TEST", "1");
    qputenv("EC_EIS_SKIP_PYIMPSPEC", "1");
    if (qEnvironmentVariableIsEmpty("EC_EIS_INTEGRATION_CDC"))
        qputenv("EC_EIS_INTEGRATION_CDC", "[R([RC])]");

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
        qWarning().noquote() << "[eis.preview.integration] failed to load" << pluginPath
                             << pluginLoader.errorString();
        return 2;
    }

    QTimer::singleShot(45000, &app, []() {
        qWarning().noquote() << "[eis.preview.integration] AUTOTEST_FAIL timeout";
        QCoreApplication::exit(1);
    });

    engine.loadFromModule("ec.EIS", "EisWorkspacePage");
    if (engine.rootObjects().isEmpty()) {
        qWarning().noquote() << "[eis.preview.integration] failed to load EisWorkspacePage";
        return 2;
    }

    qInfo().noquote() << "[eis.preview.integration] waiting for container preview";
    return app.exec();
}
