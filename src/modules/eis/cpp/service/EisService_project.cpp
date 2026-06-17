#include "EisService.h"

#include "EisEngine.h"



namespace Ms {

void EisService::initDemoDataSet()
{
    if (!m_project.dataSets().isEmpty())
        return;
    static const double freqs[] = {
        10000, 7943.3, 6309.6, 5011.9, 3981.1, 3162.3, 2511.9, 1995.3, 1584.9, 1258.9,
        1000, 794.33, 630.96, 501.19, 398.11, 316.23, 251.19, 199.53, 158.49, 125.89,
        100, 79.433, 63.096, 50.119, 39.811, 31.623, 25.119, 19.953, 15.849, 12.589};
    static const double re[] = {
        103.1, 102.8, 102.2, 101.4, 100.3, 98.9, 97.1, 94.9, 92.2, 88.9,
        85.0, 80.4, 75.1, 69.0, 62.0, 54.0, 45.0, 35.0, 24.0, 12.0,
        -1.0, -15.0, -30.0, -47.0, -65.0, -85.0, -106.0, -128.0, -151.0, -175.0};
    static const double im[] = {
        -11.2, -12.5, -14.1, -16.2, -18.8, -22.1, -26.0, -30.8, -36.5, -43.2,
        -51.0, -59.8, -70.2, -82.5, -97.0, -114.0, -134.0, -158.0, -186.0, -220.0,
        -260.0, -305.0, -355.0, -410.0, -470.0, -535.0, -605.0, -680.0, -760.0, -845.0};
    QVector<double> f, zr, zi;
    for (int i = 0; i < 30; ++i) {
        f.append(freqs[i]);
        zr.append(re[i]);
        zi.append(im[i]);
    }
    EisDataSet ds = EisDataSet::fromSpectrumArrays(f, zr, zi, QStringLiteral("Test"));
    m_project.addDataSet(ds);
    setActiveDataSetUuid(ds.uuid);
    emit dataSetsChanged();
}

void EisService::newProject()
{
    m_project = EisProject();
    m_activeDataSetUuid.clear();
    m_activeFitUuid.clear();
    m_activeSimulationUuid.clear();
    m_spectrumRows.clear();
    setLastError({});
    emit projectChanged();
    emit dataSetsChanged();
    emit activeDataSetChanged();
    emit spectrumRowsChanged();
    emit fitsChanged();
    emit simulationsChanged();
}

bool EisService::loadProject(const QString &path)
{
    setBusy(true);
    QString err;
    const bool ok = m_project.loadFromFile(path, &err);
    setBusy(false);
    if (!ok) {
        setLastError(err);
        emit errorOccurred(err);
        return false;
    }
    setLastError({});
    if (!m_project.dataSets().isEmpty())
        setActiveDataSetUuid(m_project.dataSets().first().uuid);
    emit projectChanged();
    emit dataSetsChanged();
    emit simulationsChanged();
    return true;
}

bool EisService::saveProject(const QString &path)
{
    QString err;
    const bool ok = m_project.saveToFile(path, &err);
    if (!ok) {
        setLastError(err);
        emit errorOccurred(err);
    }
    return ok;
}

bool EisService::validateCdc(const QString &cdc)
{
    QString err;
    const bool ok = EisEngine::validateCdc(cdc, &err);
    if (!ok)
        setLastError(err);
    return ok;
}

} // namespace Ms
