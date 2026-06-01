/**
 * Headless performFit smoke test (no primary-host / QML).
 * Exit 0 when fitFinished is observed; 1 on timeout or fit error.
 */
#include "EisService.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDebug>
#include <QtCore/QTimer>

#include <cstdio>

using namespace Ms;

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

    EisService service;
    int exitCode = 1;

    QObject::connect(&service, &EisService::fitFinished, &app, [&]() {
        std::fprintf(stderr, "[eis.selftest] AUTOTEST_PASS fitFinished\n");
        std::fflush(stderr);
        exitCode = 0;
        QTimer::singleShot(50, &app, &QCoreApplication::quit);
    });
    QObject::connect(&service, &EisService::errorOccurred, &app, [&](const QString &msg) {
        qWarning().noquote() << "[eis.selftest] error:" << msg;
    });

    QTimer::singleShot(15000, &app, [&]() {
        qWarning().noquote() << "[eis.selftest] AUTOTEST_FAIL timeout";
        app.quit();
    });

    service.initDemoDataSet();
    const QVariantMap settings = service.defaultFitSettings();
    if (!service.performFit(settings)) {
        qWarning().noquote() << "[eis.selftest] performFit rejected:" << service.lastError();
        return 2;
    }

    const int rc = app.exec();
    return rc == 0 ? exitCode : 3;
}
