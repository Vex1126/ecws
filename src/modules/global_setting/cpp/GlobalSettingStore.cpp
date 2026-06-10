#include "GlobalSettingStore.h"

#include <QtCore/QDateTime>
#include <QtCore/QSettings>
#include <QtCore/QStandardPaths>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

namespace {

constexpr auto kGroup = "global_setting";

} // namespace

GlobalSettingStore::GlobalSettingStore(QObject *parent)
    : QObject(parent)
{
    loadPersistedData();
}

GlobalSettingStore *GlobalSettingStore::create(QQmlEngine *engine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    auto *store = new GlobalSettingStore();
    engine->setObjectOwnership(store, QQmlEngine::CppOwnership);
    return store;
}

QString GlobalSettingStore::defaultLineFrequency()
{
    return QStringLiteral("50Hz");
}

QString GlobalSettingStore::defaultVoltageAxis()
{
    return QStringLiteral("positive-left");
}

QString GlobalSettingStore::defaultCurrentAxis()
{
    return QStringLiteral("positive-up");
}

QString GlobalSettingStore::defaultCurrentPolarity()
{
    return QStringLiteral("anodic-positive");
}

int GlobalSettingStore::defaultDataLength()
{
    return 256;
}

bool GlobalSettingStore::defaultTimeSyncEnabled()
{
    return true;
}

bool GlobalSettingStore::isValidDataLength(int value)
{
    static const int kAllowed[] = {256, 512, 1024, 2048, 4096, 8192, 16384};
    for (int allowed : kAllowed) {
        if (value == allowed)
            return true;
    }
    return false;
}

QVariantMap GlobalSettingStore::snapshot() const
{
    QVariantMap map;
    map.insert(QStringLiteral("lineFrequency"), m_lineFrequency);
    map.insert(QStringLiteral("axisDirection"),
               QVariantMap{
                   {QStringLiteral("voltage"), m_voltageAxis},
                   {QStringLiteral("current"), m_currentAxis},
               });
    map.insert(QStringLiteral("currentPolarity"), m_currentPolarity);
    map.insert(QStringLiteral("dataLength"), m_dataLength);
    map.insert(QStringLiteral("timeSync"),
               QVariantMap{{QStringLiteral("enabled"), m_timeSyncEnabled}});
    return map;
}

bool GlobalSettingStore::matchesDraft(const QString &lineFrequency,
                                      const QVariantMap &axisDirection,
                                      const QString &currentPolarity,
                                      int dataLength,
                                      const QVariantMap &timeSync) const
{
    const auto voltage = axisDirection.value(QStringLiteral("voltage")).toString();
    const auto current = axisDirection.value(QStringLiteral("current")).toString();
    const bool syncEnabled = timeSync.value(QStringLiteral("enabled")).toBool();

    return lineFrequency == m_lineFrequency
           && voltage == m_voltageAxis
           && current == m_currentAxis
           && currentPolarity == m_currentPolarity
           && dataLength == m_dataLength
           && syncEnabled == m_timeSyncEnabled;
}

bool GlobalSettingStore::save(const QString &lineFrequency,
                              const QVariantMap &axisDirection,
                              const QString &currentPolarity,
                              int dataLength,
                              const QVariantMap &timeSync)
{
    const auto voltage = axisDirection.value(QStringLiteral("voltage")).toString();
    const auto current = axisDirection.value(QStringLiteral("current")).toString();
    const bool syncEnabled = timeSync.value(QStringLiteral("enabled")).toBool();

    if (lineFrequency != QStringLiteral("50Hz") && lineFrequency != QStringLiteral("60Hz"))
        return false;
    if (voltage != QStringLiteral("positive-left") && voltage != QStringLiteral("positive-right"))
        return false;
    if (current != QStringLiteral("positive-up") && current != QStringLiteral("positive-down"))
        return false;
    if (currentPolarity != QStringLiteral("anodic-positive")
        && currentPolarity != QStringLiteral("cathodic-positive")) {
        return false;
    }
    if (!isValidDataLength(dataLength))
        return false;

    applyValues(lineFrequency, voltage, current, currentPolarity, dataLength, syncEnabled, true);
    return true;
}

bool GlobalSettingStore::resetToDefaults()
{
    applyValues(defaultLineFrequency(),
                defaultVoltageAxis(),
                defaultCurrentAxis(),
                defaultCurrentPolarity(),
                defaultDataLength(),
                defaultTimeSyncEnabled(),
                true);
    return true;
}

QString GlobalSettingStore::syncTimeToDeviceNow()
{
    const auto now = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd hh:mm:ss"));
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);
    settings.setValue(QStringLiteral("%1/last_manual_sync").arg(kGroup), now);
    return now;
}

void GlobalSettingStore::applyValues(const QString &lineFrequency,
                                     const QString &voltageAxis,
                                     const QString &currentAxis,
                                     const QString &currentPolarity,
                                     int dataLength,
                                     bool timeSyncEnabled,
                                     bool persist)
{
    const bool changed = lineFrequency != m_lineFrequency
                         || voltageAxis != m_voltageAxis
                         || currentAxis != m_currentAxis
                         || currentPolarity != m_currentPolarity
                         || dataLength != m_dataLength
                         || timeSyncEnabled != m_timeSyncEnabled;

    m_lineFrequency = lineFrequency;
    m_voltageAxis = voltageAxis;
    m_currentAxis = currentAxis;
    m_currentPolarity = currentPolarity;
    m_dataLength = dataLength;
    m_timeSyncEnabled = timeSyncEnabled;

    if (persist)
        this->persist();

    if (changed)
        emit settingsChanged();
}

void GlobalSettingStore::loadPersistedData()
{
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);
    settings.beginGroup(QString::fromUtf8(kGroup));

    const auto lineFrequency = settings.value(QStringLiteral("line_frequency"), defaultLineFrequency())
                                   .toString();
    const auto voltageAxis = settings.value(QStringLiteral("voltage_axis"), defaultVoltageAxis())
                                 .toString();
    const auto currentAxis = settings.value(QStringLiteral("current_axis"), defaultCurrentAxis())
                                 .toString();
    const auto currentPolarity = settings.value(QStringLiteral("current_polarity"),
                                                defaultCurrentPolarity())
                                       .toString();
    const auto dataLength = settings.value(QStringLiteral("data_length"), defaultDataLength()).toInt();
    const auto timeSyncEnabled = settings.value(QStringLiteral("time_sync_enabled"),
                                                defaultTimeSyncEnabled())
                                     .toBool();

    settings.endGroup();

    const int resolvedDataLength = isValidDataLength(dataLength) ? dataLength : defaultDataLength();
    const auto resolvedLineFrequency = (lineFrequency == QStringLiteral("50Hz")
                                        || lineFrequency == QStringLiteral("60Hz"))
                                           ? lineFrequency
                                           : defaultLineFrequency();
    const auto resolvedVoltageAxis = (voltageAxis == QStringLiteral("positive-left")
                                      || voltageAxis == QStringLiteral("positive-right"))
                                         ? voltageAxis
                                         : defaultVoltageAxis();
    const auto resolvedCurrentAxis = (currentAxis == QStringLiteral("positive-up")
                                      || currentAxis == QStringLiteral("positive-down"))
                                         ? currentAxis
                                         : defaultCurrentAxis();
    const auto resolvedPolarity = (currentPolarity == QStringLiteral("anodic-positive")
                                   || currentPolarity == QStringLiteral("cathodic-positive"))
                                      ? currentPolarity
                                      : defaultCurrentPolarity();

    applyValues(resolvedLineFrequency,
                resolvedVoltageAxis,
                resolvedCurrentAxis,
                resolvedPolarity,
                resolvedDataLength,
                timeSyncEnabled,
                false);
}

void GlobalSettingStore::persist()
{
    QSettings settings(QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation),
                       QSettings::IniFormat);
    settings.beginGroup(QString::fromUtf8(kGroup));
    settings.setValue(QStringLiteral("line_frequency"), m_lineFrequency);
    settings.setValue(QStringLiteral("voltage_axis"), m_voltageAxis);
    settings.setValue(QStringLiteral("current_axis"), m_currentAxis);
    settings.setValue(QStringLiteral("current_polarity"), m_currentPolarity);
    settings.setValue(QStringLiteral("data_length"), m_dataLength);
    settings.setValue(QStringLiteral("time_sync_enabled"), m_timeSyncEnabled);
    settings.endGroup();
}

} // namespace Ms
