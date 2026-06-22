#include "ClipboardHelper.h"
#include <QCoreApplication>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("qml-benchtop"));

    QQuickStyle::setStyle(QStringLiteral("Fusion"));

    QQmlApplicationEngine engine;
    ClipboardHelper *clipboard = new ClipboardHelper(&app);
    engine.rootContext()->setContextProperty(QStringLiteral("appClipboard"), clipboard);
    engine.addImportPath(QCoreApplication::applicationDirPath());

    // 必须用可被 qmldir 注册的类型名（勿用 main.qml：多数情况下不会生成模块类型）
    engine.loadFromModule(QStringLiteral("QmlBenchtop"), QStringLiteral("BenchtopApp"));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}