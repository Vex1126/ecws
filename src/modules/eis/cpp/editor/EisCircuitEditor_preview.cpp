#include "EisCircuitEditor.h"

#include "EisImpedanceCore.h"
#include "EisImpedancePolicy.h"
#include "EisPyimpspecBridge.h"

#include <QHash>
#include <QtConcurrent/QtConcurrentRun>



namespace Ms {

namespace {

void copyParameterUserState(QVariantMap *row, const QVariantMap &previous)
{
    static const char *kKeys[] = {
        "value", "fixed", "lower_limit", "upper_limit", "lower_enabled", "upper_enabled",
    };
    for (const char *key : kKeys) {
        if (previous.contains(QLatin1String(key)))
            row->insert(QLatin1String(key), previous.value(QLatin1String(key)));
    }
}

} // namespace

void EisCircuitEditor::mergePreviousParameterState(const QVariantList &previous)
{
    if (previous.isEmpty() || m_parameters.isEmpty())
        return;

    QHash<QString, QVariantMap> previousById;
    previousById.reserve(previous.size());
    for (const QVariant &value : previous) {
        const QVariantMap row = value.toMap();
        const QString id = row.value(QStringLiteral("id")).toString();
        if (!id.isEmpty())
            previousById.insert(id, row);
    }
    if (previousById.isEmpty())
        return;

    for (int i = 0; i < m_parameters.size(); ++i) {
        QVariantMap row = m_parameters.at(i).toMap();
        const auto it = previousById.constFind(row.value(QStringLiteral("id")).toString());
        if (it == previousById.constEnd())
            continue;
        copyParameterUserState(&row, it.value());
        m_parameters[i] = row;
    }
}

void EisCircuitEditor::syncExtendedCdcFromParameters()
{
    if (!m_circuitValid || m_basicCdc.isEmpty() || !m_parametersReady)
        return;

    const EisImpedanceCore::SimulateResult sim =
        EisImpedanceCore::simulate(m_basicCdc, m_parameters, {}, m_numPerDecade);
    if (sim.ok && !sim.extendedCdc.isEmpty())
        m_extendedCdc = sim.extendedCdc;
}

void EisCircuitEditor::setPreviewDataRows(const QVariantList &rows)
{
    m_dataPreviewRows = rows;
    extractPreviewFrequencies();
    emit previewChanged();
    if (m_parametersReady)
        m_previewDebounce.start();
}

void EisCircuitEditor::setNumPerDecade(int n)
{
    m_numPerDecade = qMax(1, n);
}

void EisCircuitEditor::extractPreviewFrequencies()
{
    m_previewFrequencies.clear();
    for (const QVariant &v : m_dataPreviewRows) {
        const QVariantMap row = v.toMap();
        const double f = row.value(QStringLiteral("freq")).toDouble();
        if (f > 0)
            m_previewFrequencies.append(f);
    }
}

void EisCircuitEditor::setUseAdmittanceUnits(bool on)
{
    if (m_useAdmittanceUnits == on)
        return;
    m_useAdmittanceUnits = on;
    emit previewChanged();
}

void EisCircuitEditor::refreshParameters()
{
    const QVariantList previous = m_parameters;
    m_parameters.clear();
    m_parametersReady = false;
    m_pyimpspecError.clear();
    if (!m_circuitValid || m_basicCdc.isEmpty()) {
        emit parametersChanged();
        return;
    }

    const EisImpedanceCore::CircuitParametersResult built =
        EisImpedanceCore::circuitParameters(m_basicCdc);
    if (built.ok) {
        m_useCppImpedance = true;
        m_parameters = built.parameters;
        mergePreviousParameterState(previous);
        m_extendedCdc = built.extendedCdc;
        syncExtendedCdcFromParameters();
        m_parametersReady = !m_parameters.isEmpty();
        m_pyimpspecError.clear();
        emit parametersChanged();
        m_previewDebounce.start();
        return;
    }

    m_useCppImpedance = true;
    m_pyimpspecError = built.error;
    if (m_pyimpspecError.isEmpty())
        m_pyimpspecError = QStringLiteral("C++ impedance model failed for this CDC");
    emit parametersChanged();
}

QVariantList EisCircuitEditor::parametersForBridge() const
{
    return m_parameters;
}

void EisCircuitEditor::applySimulationResult(const QVariantMap &result)
{
    if (!result.value(QStringLiteral("ok")).toBool()) {
        m_pyimpspecError = result.value(QStringLiteral("error")).toString();
        emit parametersChanged();
        return;
    }
    const QVariantList lineRows = result.value(QStringLiteral("line_rows")).toList();
    m_simPreviewRows = lineRows.isEmpty() ? result.value(QStringLiteral("marker_rows")).toList()
                                          : lineRows;
    const QString ext = result.value(QStringLiteral("extended_cdc")).toString();
    if (!ext.isEmpty())
        m_extendedCdc = ext;
    emit previewChanged();
}

void EisCircuitEditor::scheduleSimulationPreview()
{
    if (!m_circuitValid || !m_parametersReady)
        return;
    if (m_simWatcher.isRunning())
        m_simWatcher.cancel();

    const QVariantList params = parametersForBridge();
    const QVector<double> freqs = m_previewFrequencies;
    const int numPerDecade = m_numPerDecade;
    const QString extendedCdc = m_extendedCdc;
    const QString basicCdc = m_basicCdc;
    const bool useCpp = m_useCppImpedance || preferCppImpedancePath() || !pyimpspecAvailable();

    if (useCpp) {
        m_previewBusy = true;
        emit previewChanged();
        const EisImpedanceCore::SimulateResult sim =
            EisImpedanceCore::simulate(basicCdc, params, freqs, numPerDecade);
        QVariantMap out;
        out.insert(QStringLiteral("ok"), sim.ok);
        out.insert(QStringLiteral("error"), sim.error);
        out.insert(QStringLiteral("line_rows"), sim.lineRows);
        out.insert(QStringLiteral("marker_rows"), sim.markerRows);
        out.insert(QStringLiteral("extended_cdc"), sim.extendedCdc);
        m_previewBusy = false;
        applySimulationResult(out);
        emit previewChanged();
        return;
    }

    m_previewBusy = true;
    emit previewChanged();

    QFuture<QVariantMap> future = QtConcurrent::run(
        [params, freqs, numPerDecade, extendedCdc, basicCdc]() {
            QVariantMap req;
            req.insert(QStringLiteral("cmd"), QStringLiteral("simulate"));
            req.insert(QStringLiteral("extended_cdc"), extendedCdc);
            req.insert(QStringLiteral("cdc"), basicCdc);
            req.insert(QStringLiteral("parameters"), params);
            req.insert(QStringLiteral("num_per_decade"), numPerDecade);
            QVariantList freqList;
            for (double f : freqs)
                freqList.append(f);
            req.insert(QStringLiteral("frequencies"), freqList);
            return EisPyimpspecBridge::instance().invoke(req, 60000);
        });
    m_simWatcher.setFuture(future);
}

bool EisCircuitEditor::setParameterValue(int index, double value)
{
    if (index < 0 || index >= m_parameters.size())
        return false;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("value"), value);
    m_parameters[index] = row;
    syncExtendedCdcFromParameters();
    emit parameterValuesChanged();
    m_previewDebounce.start();
    return true;
}

bool EisCircuitEditor::setParameterValueById(const QString &id, double value)
{
    if (id.isEmpty())
        return false;
    for (int i = 0; i < m_parameters.size(); ++i) {
        if (m_parameters.at(i).toMap().value(QStringLiteral("id")).toString() != id)
            continue;
        return setParameterValue(i, value);
    }
    return false;
}

QVariantMap EisCircuitEditor::getParameterById(const QString &id) const
{
    if (id.isEmpty())
        return {};
    for (const QVariant &value : m_parameters) {
        const QVariantMap row = value.toMap();
        if (row.value(QStringLiteral("id")).toString() == id)
            return row;
    }
    return {};
}

bool EisCircuitEditor::setParameterFixed(int index, bool fixed)
{
    if (index < 0 || index >= m_parameters.size())
        return false;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("fixed"), fixed);
    m_parameters[index] = row;
    syncExtendedCdcFromParameters();
    emit parameterValuesChanged();
    m_previewDebounce.start();
    return true;
}

bool EisCircuitEditor::setParameterLowerLimit(int index, double limit, bool enabled)
{
    if (index < 0 || index >= m_parameters.size())
        return false;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("lower_limit"), limit);
    row.insert(QStringLiteral("lower_enabled"), enabled);
    m_parameters[index] = row;
    syncExtendedCdcFromParameters();
    emit parameterValuesChanged();
    m_previewDebounce.start();
    return true;
}

bool EisCircuitEditor::setParameterUpperLimit(int index, double limit, bool enabled)
{
    if (index < 0 || index >= m_parameters.size())
        return false;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("upper_limit"), limit);
    row.insert(QStringLiteral("upper_enabled"), enabled);
    m_parameters[index] = row;
    syncExtendedCdcFromParameters();
    emit parameterValuesChanged();
    m_previewDebounce.start();
    return true;
}

bool EisCircuitEditor::resetParameter(int index)
{
    if (index < 0 || index >= m_parameters.size())
        return false;
    QVariantMap row = m_parameters.at(index).toMap();
    row.insert(QStringLiteral("value"), row.value(QStringLiteral("default_value")));
    row.insert(QStringLiteral("fixed"), row.value(QStringLiteral("default_fixed"), false));
    row.insert(QStringLiteral("lower_limit"),
               row.value(QStringLiteral("default_lower_limit")));
    row.insert(QStringLiteral("upper_limit"),
               row.value(QStringLiteral("default_upper_limit")));
    row.insert(QStringLiteral("lower_enabled"),
               row.value(QStringLiteral("default_lower_enabled"), true));
    row.insert(QStringLiteral("upper_enabled"),
               row.value(QStringLiteral("default_upper_enabled"), false));
    m_parameters[index] = row;
    syncExtendedCdcFromParameters();
    emit parametersChanged();
    emit parameterValuesChanged();
    m_previewDebounce.start();
    return true;
}

} // namespace Ms
