#include "EisService.h"
#include "EisServiceInternal.h"

#include "EisEngine.h"
#include "EisTypes.h"

#include <QQmlEngine>
#include <QJSEngine>
#include <QDateTime>

using namespace Ms::EisServiceDetail;


namespace Ms {

EisService::EisService(QObject *parent)
    : QObject(parent)
{
    m_circuitEditor.clear();
    m_pendingFitSettings = defaultFitSettings();
    m_pendingSimulationSettings = defaultSimulationSettings();
    connect(&m_performSimulationWatcher, &QFutureWatcher<EisSimulationJobResult>::finished, this,
            &EisService::onPerformSimulationFinished, Qt::QueuedConnection);
    connect(&m_loadDataWatcher, &QFutureWatcher<EisLoadDataJobResult>::finished, this,
            &EisService::onLoadDataSetFilesFinished);
    connect(&m_circuitPreviewWatcher, &QFutureWatcher<QVariantMap>::finished, this,
            &EisService::onCircuitPreviewLayoutFinished, Qt::QueuedConnection);
}

EisService *EisService::create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    static EisService instance;
    QQmlEngine::setObjectOwnership(&instance, QQmlEngine::CppOwnership);
    if (qmlEngine)
        qmlEngine->setObjectOwnership(&instance, QQmlEngine::CppOwnership);
    return &instance;
}

QString EisService::projectLabel() const { return m_project.label(); }
QString EisService::projectUuid() const { return m_project.uuid(); }

QString EisService::activeDataSetUuid() const { return m_activeDataSetUuid; }

void EisService::setActiveDataSetUuid(const QString &uuid)
{
    if (m_activeDataSetUuid == uuid)
        return;
    m_activeDataSetUuid = uuid;
    m_activeFitUuid.clear();
    refreshSpectrumRows();
    emit activeDataSetChanged();
    emit spectrumRowsChanged();
    emit fitsChanged();
}

QString EisService::activeFitUuid() const { return m_activeFitUuid; }
QString EisService::activeSimulationUuid() const { return m_activeSimulationUuid; }

bool EisService::autotestMode() const
{
    return qEnvironmentVariableIntValue("EC_EIS_AUTOTEST") != 0;
}

bool EisService::integrationTestMode() const
{
    return qEnvironmentVariableIntValue("EC_EIS_INTEGRATION_TEST") != 0;
}

QString EisService::integrationTestCdc() const
{
    const QByteArray env = qgetenv("EC_EIS_INTEGRATION_CDC");
    if (!env.isEmpty())
        return QString::fromUtf8(env);
    return QStringLiteral("[R([RC])]");
}

QVariantList EisService::dataSetSummaries() const
{
    QVariantList out;
    for (const EisDataSet &ds : m_project.dataSets()) {
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), ds.uuid);
        m.insert(QStringLiteral("name"), ds.label);
        m.insert(QStringLiteral("label"), ds.label);
        m.insert(QStringLiteral("path"), ds.path);
        m.insert(QStringLiteral("pointCount"), ds.pointCount(true));
        out.append(m);
    }
    return out;
}

QVariantList EisService::spectrumRows() const { return m_spectrumRows; }

QVariantList EisService::fitSummaries() const
{
    if (m_activeDataSetUuid.isEmpty())
        return {};
    QVariantList out;
    for (const QVariant &v : m_project.fitResults(m_activeDataSetUuid)) {
        const QVariantMap fit = v.toMap();
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), fit.value(QStringLiteral("uuid")));
        const QVariantMap settings = fit.value(QStringLiteral("settings")).toMap();
        QString cdc = settings.value(QStringLiteral("cdc")).toString().trimmed();
        if (cdc.isEmpty())
            cdc = fit.value(QStringLiteral("cdc")).toString();
        if (cdc.startsWith(QLatin1Char('[')) && cdc.endsWith(QLatin1Char(']')))
            cdc = cdc.mid(1, cdc.size() - 2);
        m.insert(QStringLiteral("cdc"), cdc);
        m.insert(QStringLiteral("pseudo_chisqr"), fit.value(QStringLiteral("pseudo_chisqr")));
        const qint64 ts = fit.value(QStringLiteral("timestamp")).toLongLong();
        if (ts > 0)
            m.insert(QStringLiteral("timestamp"),
                     QDateTime::fromSecsSinceEpoch(ts).toString(QStringLiteral("yyyy-MM-dd hh:mm:ss")));
        else
            m.insert(QStringLiteral("timestamp"), fit.value(QStringLiteral("timestamp")));
        out.append(m);
    }
    return out;
}

QVariantList EisService::simulationSummaries() const
{
    QVariantList out;
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        QVariantMap m;
        m.insert(QStringLiteral("uuid"), sim.value(QStringLiteral("uuid")));
        const QVariantMap settings = sim.value(QStringLiteral("settings")).toMap();
        QString cdc = settings.value(QStringLiteral("basic_cdc")).toString().trimmed();
        if (cdc.isEmpty())
            cdc = settings.value(QStringLiteral("cdc")).toString().trimmed();
        if (cdc.isEmpty())
            cdc = sim.value(QStringLiteral("cdc")).toString();
        if (cdc.startsWith(QLatin1Char('[')) && cdc.endsWith(QLatin1Char(']')))
            cdc = cdc.mid(1, cdc.size() - 2);
        m.insert(QStringLiteral("cdc"), cdc);
        const qint64 ts = sim.value(QStringLiteral("timestamp")).toLongLong();
        if (ts > 0)
            m.insert(QStringLiteral("timestamp"),
                     QDateTime::fromSecsSinceEpoch(ts).toString(QStringLiteral("yyyy-MM-dd hh:mm:ss")));
        else
            m.insert(QStringLiteral("timestamp"), sim.value(QStringLiteral("timestamp")));
        out.append(m);
    }
    return out;
}

QVariantMap EisService::slimFitMapForQml(const QVariantMap &full)
{
    if (full.isEmpty())
        return {};
    static const char *scalarKeys[] = {
        "uuid",        "timestamp",   "cdc",           "parameters", "settings",
        "statisticsText", "pseudo_chisqr", "chisqr",   "red_chisqr", "aic",
        "bic",         "ndata",       "nfree",         "nfev",       "method",
        "weight",      "mask",
    };
    QVariantMap slim;
    for (const char *key : scalarKeys) {
        const QString qkey = QString::fromUtf8(key);
        if (full.contains(qkey))
            slim.insert(qkey, full.value(qkey));
    }
    return slim;
}

QVariantMap EisService::activeFitResult() const
{
    if (m_activeDataSetUuid.isEmpty() || m_activeFitUuid.isEmpty())
        return {};
    for (const QVariant &v : m_project.fitResults(m_activeDataSetUuid)) {
        const QVariantMap fit = v.toMap();
        if (fit.value(QStringLiteral("uuid")).toString() == m_activeFitUuid)
            return slimFitMapForQml(fit);
    }
    return {};
}

QVariantList EisService::activeFitParameterRows() const
{
    return parameterRowsFromFitMap(activeFitResult());
}

QVariantMap EisService::activeSimulationResult() const
{
    if (m_activeSimulationUuid.isEmpty())
        return {};
    for (const QVariant &v : m_project.simulations()) {
        const QVariantMap sim = v.toMap();
        if (sim.value(QStringLiteral("uuid")).toString() == m_activeSimulationUuid)
            return sim;
    }
    return {};
}

QStringList EisService::cnlsMethodLabels() const { return Ms::cnlsMethodLabels(); }
QStringList EisService::fitWeightLabels() const { return Ms::fitWeightLabels(); }

QVariantMap EisService::defaultFitSettings() const
{
    QVariantMap m;
    m.insert(QStringLiteral("cdc"), QStringLiteral("R(RQ)(RQ)"));
    m.insert(QStringLiteral("method"), QStringLiteral("auto"));
    m.insert(QStringLiteral("weight"), QStringLiteral("auto"));
    m.insert(QStringLiteral("max_nfev"), 1000);
    m.insert(QStringLiteral("timeout"), 0);
    return m;
}

QVariantMap EisService::defaultSimulationSettings() const
{
    QVariantMap m;
    m.insert(QStringLiteral("cdc"), QStringLiteral("R([RW]C)"));
    m.insert(QStringLiteral("min_frequency"), 0.01);
    m.insert(QStringLiteral("max_frequency"), 1.0e5);
    m.insert(QStringLiteral("num_per_decade"), 1);
    return m;
}

static QVariantMap mergeSettingsWithDefaults(const QVariantMap &defaults,
                                             const QVariantMap &pending)
{
    QVariantMap merged = defaults;
    for (auto it = pending.constBegin(); it != pending.constEnd(); ++it)
        merged.insert(it.key(), it.value());
    return merged;
}

QVariantMap EisService::pendingFitSettings() const
{
    return mergeSettingsWithDefaults(defaultFitSettings(), m_pendingFitSettings);
}

QVariantMap EisService::pendingSimulationSettings() const
{
    return mergeSettingsWithDefaults(defaultSimulationSettings(), m_pendingSimulationSettings);
}

} // namespace Ms
