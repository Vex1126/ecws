#include "EisCeresFitter.h"
#include "EisDataSet.h"
#include "EisEngine.h"
#include "EisPyimpspecBridge.h"

#include <QtCore/QDebug>
#include <cmath>
#include <cstdlib>

int main()
{
    if (!EisPyimpspecBridge::instance().isAvailable()) {
        qWarning() << "SKIP: pyimpspec not available";
        return EXIT_SUCCESS;
    }
    if (!EisCeresFitter::isAvailable()) {
        qWarning() << "SKIP: Ceres not compiled (MS_EIS_HAS_CERES)";
        return EXIT_SUCCESS;
    }

    Ms::EisDataSet ds;
    QVector<double> f, re, im;
    for (int i = 0; i < 20; ++i) {
        const double freq = std::pow(10.0, 5.0 - i * 0.25);
        f.append(freq);
        re.append(100.0 + 150.0 / (1.0 + std::pow(2.0 * M_PI * freq * 1e-5 * 250.0, 2)));
        im.append(-2.0 * M_PI * freq * 1e-5 * 250.0 * 150.0
                  / (1.0 + std::pow(2.0 * M_PI * freq * 1e-5 * 250.0, 2)));
    }
    ds.frequencies = f;
    ds.realImpedances = re;
    ds.imagImpedances = im;
    ds.uuid = QStringLiteral("test");
    ds.label = QStringLiteral("synthetic");

    Ms::EisFitSettingsDto settings;
    settings.cdc = QStringLiteral("R(RQ)");
    settings.weight = Ms::EisFitWeight::Modulus;
    settings.maxNfev = 200;

    QString err;
    const QVariantMap fit = Ms::EisCeresFitter::fit(ds, settings, &err);
    if (fit.isEmpty()) {
        qCritical() << "Ceres fit failed:" << err;
        return EXIT_FAILURE;
    }
    qInfo() << "Ceres fit OK chisqr=" << fit.value(QStringLiteral("chisqr")).toDouble()
            << "nfev=" << fit.value(QStringLiteral("nfev")).toInt();
    return EXIT_SUCCESS;
}
