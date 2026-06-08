#include "EisPyimpspecBridge.h"
#include "EisImpedancePolicy.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QProcessEnvironment>
#include <QStandardPaths>

namespace Ms {

namespace {

QStringList fallbackElementSymbols()
{
    // Built-in 21 (pyimpspec 5.x, plan appendix E) when bridge unavailable.
    return {QStringLiteral("C"),   QStringLiteral("G"),   QStringLiteral("Ga"),
            QStringLiteral("H"),   QStringLiteral("Ha"),  QStringLiteral("L"),
            QStringLiteral("La"),  QStringLiteral("Ls"),  QStringLiteral("Q"),
            QStringLiteral("R"),   QStringLiteral("Tlm"), QStringLiteral("Tlmbo"),
            QStringLiteral("Tlmbq"), QStringLiteral("Tlmbs"), QStringLiteral("Tlmno"),
            QStringLiteral("Tlmnq"), QStringLiteral("Tlmns"), QStringLiteral("W"),
            QStringLiteral("Wo"),  QStringLiteral("Ws"),  QStringLiteral("Zarc")};
}

} // namespace

EisPyimpspecBridge &EisPyimpspecBridge::instance()
{
    static EisPyimpspecBridge bridge;
    return bridge;
}

QString EisPyimpspecBridge::resolvePythonExecutable() const
{
    const QByteArray env = qgetenv("EC_EIS_PYTHON");
    if (!env.isEmpty())
        return QString::fromLocal8Bit(env);

    const QStringList candidates = {QStringLiteral("python3"), QStringLiteral("python"),
                                    QStringLiteral("py")};
    for (const QString &exe : candidates) {
        QProcess proc;
        proc.start(exe, {QStringLiteral("-c"), QStringLiteral("import pyimpspec")});
        if (proc.waitForFinished(8000) && proc.exitCode() == 0)
            return exe;
    }
    return QStringLiteral("python");
}

QString EisPyimpspecBridge::resolveScriptPath() const
{
    const QByteArray env = qgetenv("EC_EIS_PYIMPSPEC_SCRIPT");
    if (!env.isEmpty()) {
        const QString p = QString::fromLocal8Bit(env);
        if (QFile::exists(p))
            return p;
    }

    const QString appDir = QCoreApplication::applicationDirPath();
    const QStringList candidates = {
        appDir + QStringLiteral("/scripts/eis_pyimpspec_bridge.py"),
        appDir + QStringLiteral("/../scripts/eis_pyimpspec_bridge.py"),
        appDir + QStringLiteral("/../../src/modules/eis/scripts/eis_pyimpspec_bridge.py"),
    };
    for (const QString &p : candidates) {
        if (QFile::exists(p))
            return QFileInfo(p).absoluteFilePath();
    }
    return candidates.constLast();
}

bool EisPyimpspecBridge::probeOnce() const
{
    if (m_probed)
        return m_available;
    m_probed = true;
    m_available = false;
    m_lastError.clear();

    if (!qEnvironmentVariableIsEmpty("EC_EIS_SKIP_PYIMPSPEC")) {
        m_lastError = QStringLiteral("EC_EIS_SKIP_PYIMPSPEC is set");
        return false;
    }
    if (preferCppImpedancePath()) {
        m_lastError = QStringLiteral("C++ impedance path forced (MS_EIS_FORCE_CPP_IMPEDANCE / EC_EIS_FORCE_CPP_IMPEDANCE)");
        return false;
    }

    const QString script = resolveScriptPath();
    if (!QFile::exists(script)) {
        m_lastError = QStringLiteral("pyimpspec bridge script not found: %1").arg(script);
        return false;
    }

    QVariantMap req;
    req.insert(QStringLiteral("cmd"), QStringLiteral("ping"));
    const QVariantMap res = invoke(req, 15000);
    m_available = res.value(QStringLiteral("ok")).toBool();
    if (!m_available)
        m_lastError = res.value(QStringLiteral("error")).toString();
    return m_available;
}

bool EisPyimpspecBridge::isAvailable() const
{
    return probeOnce();
}

QVariantMap EisPyimpspecBridge::invoke(const QVariantMap &request, int timeoutMs) const
{
    QVariantMap fail;
    fail.insert(QStringLiteral("ok"), false);

    const QString script = resolveScriptPath();
    if (!QFile::exists(script)) {
        fail.insert(QStringLiteral("error"),
                    QStringLiteral("Bridge script missing: %1").arg(script));
        m_lastError = fail.value(QStringLiteral("error")).toString();
        return fail;
    }

    QProcess proc;
    proc.setProgram(resolvePythonExecutable());
    proc.setArguments({script});
    proc.setProcessChannelMode(QProcess::SeparateChannels);
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    proc.setProcessEnvironment(env);
    proc.start();
    if (!proc.waitForStarted(5000)) {
        fail.insert(QStringLiteral("error"), QStringLiteral("Failed to start Python"));
        m_lastError = fail.value(QStringLiteral("error")).toString();
        return fail;
    }

    const QJsonDocument doc = QJsonDocument::fromVariant(request);
    proc.write(doc.toJson(QJsonDocument::Compact));
    proc.closeWriteChannel();
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        fail.insert(QStringLiteral("error"), QStringLiteral("pyimpspec bridge timed out"));
        m_lastError = fail.value(QStringLiteral("error")).toString();
        return fail;
    }

    const QByteArray out = proc.readAllStandardOutput();
    const QByteArray err = proc.readAllStandardError();
    QJsonParseError parseErr;
    const QJsonDocument resp = QJsonDocument::fromJson(out, &parseErr);
    if (parseErr.error != QJsonParseError::NoError || !resp.isObject()) {
        fail.insert(QStringLiteral("error"),
                    QStringLiteral("Invalid bridge response (%1): %2")
                        .arg(parseErr.errorString(), QString::fromUtf8(err.left(400))));
        m_lastError = fail.value(QStringLiteral("error")).toString();
        return fail;
    }

    return resp.object().toVariantMap();
}

void EisPyimpspecBridge::clearElementCache()
{
    m_cachedSymbols.clear();
}

QStringList EisPyimpspecBridge::elementPaletteSymbols() const
{
    if (!m_cachedSymbols.isEmpty())
        return m_cachedSymbols;

    if (!isAvailable()) {
        m_cachedSymbols = fallbackElementSymbols();
        return m_cachedSymbols;
    }

    QVariantMap req;
    req.insert(QStringLiteral("cmd"), QStringLiteral("list_elements"));
    const QVariantMap res = invoke(req, 20000);
    if (!res.value(QStringLiteral("ok")).toBool()) {
        m_cachedSymbols = fallbackElementSymbols();
        return m_cachedSymbols;
    }

    QStringList symbols;
    const QVariantList elements = res.value(QStringLiteral("elements")).toList();
    for (const QVariant &v : elements) {
        const QVariantMap m = v.toMap();
        const QString sym = m.value(QStringLiteral("symbol")).toString().trimmed();
        if (!sym.isEmpty() && !symbols.contains(sym))
            symbols.append(sym);
    }
    if (symbols.isEmpty())
        symbols = fallbackElementSymbols();
    m_cachedSymbols = symbols;
    return m_cachedSymbols;
}

} // namespace Ms
