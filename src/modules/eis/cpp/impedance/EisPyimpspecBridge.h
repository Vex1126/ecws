#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantMap>

namespace Ms {

/** Subprocess bridge to scripts/eis_pyimpspec_bridge.py (pyimpspec). */
class EisPyimpspecBridge
{
public:
    static EisPyimpspecBridge &instance();

    bool isAvailable() const;
    QString lastError() const { return m_lastError; }

    QVariantMap invoke(const QVariantMap &request, int timeoutMs = 45000) const;

    QStringList elementPaletteSymbols() const;
    void clearElementCache();

private:
    EisPyimpspecBridge() = default;

    QString resolveScriptPath() const;
    QString resolvePythonExecutable() const;
    bool probeOnce() const;

    mutable QString m_lastError;
    mutable QStringList m_cachedSymbols;
    mutable bool m_probed = false;
    mutable bool m_available = false;
};

} // namespace Ms
