/**
 * Fitting-tab circuit preview integration (production path):
 * scheduleCircuitPreviewLayout → circuitLayoutFromCdc → previewLayoutFromCdc.
 *
 * Verifies Container sub-circuit CDC [R([RC])] renders a Ctr node in layout.
 */
#include "EisService.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QEventLoop>
#include <QtCore/QTimer>

#include <cstdio>
#include <cstdlib>

using namespace Ms;

static bool layoutHasContainerSubcircuit(const QVariantMap &layout, QString *detailOut)
{
    const QVariantList nodes = layout.value(QStringLiteral("nodes")).toList();
    if (nodes.isEmpty()) {
        if (detailOut)
            *detailOut = QStringLiteral("no nodes");
        return false;
    }

    bool hasCtr = false;
    for (const QVariant &v : nodes) {
        const QVariantMap n = v.toMap();
        const QString kind = n.value(QStringLiteral("kind")).toString();
        const QString label = n.value(QStringLiteral("label")).toString();
        if (kind == QLatin1String("container") || label.contains(QLatin1String("Ctr"))) {
            hasCtr = true;
            if (!label.contains(QLatin1String("RC"))) {
                if (detailOut)
                    *detailOut = QStringLiteral("Ctr without RC in label: %1").arg(label);
                return false;
            }
        }
    }
    if (!hasCtr) {
        if (detailOut)
            *detailOut = QStringLiteral("no container node in %1 nodes").arg(nodes.size());
        return false;
    }
    if (detailOut)
        *detailOut = QStringLiteral("OK nodes=%1").arg(nodes.size());
    return true;
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    qputenv("EC_EIS_SKIP_PYIMPSPEC", "1");

    const QString cdc = qEnvironmentVariableIsEmpty("EC_EIS_PREVIEW_CDC")
                          ? QStringLiteral("[R([RC])]")
                          : QString::fromUtf8(qgetenv("EC_EIS_PREVIEW_CDC"));

    EisService service;
    int exitCode = 1;
    QString failDetail;

    QString syncDetail;
    if (!layoutHasContainerSubcircuit(service.circuitPreviewFromCdc(cdc), &syncDetail)) {
        std::fprintf(stderr, "[preview-integration] circuitPreviewFromCdc FAIL: %s\n",
                     syncDetail.toUtf8().constData());
        return EXIT_FAILURE;
    }
    std::fprintf(stderr, "[preview-integration] sync %s\n", syncDetail.toUtf8().constData());

    QEventLoop loop;
    QObject::connect(&service, &EisService::circuitPreviewLayoutChanged, &app, [&]() {
        if (service.circuitPreviewCdc().trimmed() != cdc.trimmed())
            return;
        QString detail;
        if (layoutHasContainerSubcircuit(service.circuitPreviewLayout(), &detail)) {
            std::fprintf(stderr, "[preview-integration] async %s cdc=%s\n",
                         detail.toUtf8().constData(), cdc.toUtf8().constData());
            exitCode = 0;
            loop.quit();
        } else {
            failDetail = detail;
        }
    });

    QTimer::singleShot(10000, &loop, &QEventLoop::quit);

    service.scheduleCircuitPreviewLayout(cdc);
    loop.exec();

    if (exitCode != 0) {
        std::fprintf(stderr, "[preview-integration] FAIL cdc=%s detail=%s layoutCdc=%s nodes=%d\n",
                     cdc.toUtf8().constData(), failDetail.toUtf8().constData(),
                     service.circuitPreviewCdc().toUtf8().constData(),
                     service.circuitPreviewLayout()
                         .value(QStringLiteral("nodes"))
                         .toList()
                         .size());
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
