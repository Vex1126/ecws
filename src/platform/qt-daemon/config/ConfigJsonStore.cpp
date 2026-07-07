#include "ConfigJsonStore.h"
#include "ProcessConfigMapping.h"
#include "LoggerDll.h"
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>

static QJsonObject heartbeatToJson(const SupervisorConfig::HeartbeatConfig& h)
{
    QJsonObject o;
    o[QStringLiteral("intervalMs")] = static_cast<int>(h.intervalMs);
    o[QStringLiteral("timeoutMs")] = static_cast<int>(h.timeoutMs);
    o[QStringLiteral("maxMissedCount")] = static_cast<int>(h.maxMissedCount);
    o[QStringLiteral("suspectThresholdMs")] = static_cast<int>(h.suspectThresholdMs);
    return o;
}

static void heartbeatFromJson(const QJsonObject& o, SupervisorConfig::HeartbeatConfig& h)
{
    h.intervalMs = static_cast<uint32_t>(o.value(QStringLiteral("intervalMs")).toInt(2000));
    h.timeoutMs = static_cast<uint32_t>(o.value(QStringLiteral("timeoutMs")).toInt(10000));
    h.maxMissedCount = static_cast<uint32_t>(o.value(QStringLiteral("maxMissedCount")).toInt(3));
    h.suspectThresholdMs = static_cast<uint32_t>(o.value(QStringLiteral("suspectThresholdMs")).toInt(8000));
}

static QJsonObject recoveryToJson(const SupervisorConfig::RecoveryConfig& r)
{
    QJsonObject o;
    o[QStringLiteral("maxRestartAttempts")] = static_cast<int>(r.maxRestartAttempts);
    o[QStringLiteral("cooldownPeriodMs")] = static_cast<int>(r.cooldownPeriodMs);
    o[QStringLiteral("backoffMultiplier")] = static_cast<int>(r.backoffMultiplier);
    o[QStringLiteral("maxBackoffMs")] = static_cast<int>(r.maxBackoffMs);
    o[QStringLiteral("enableEscalation")] = r.enableEscalation;
    return o;
}

static void recoveryFromJson(const QJsonObject& o, SupervisorConfig::RecoveryConfig& r)
{
    r.maxRestartAttempts = static_cast<uint32_t>(o.value(QStringLiteral("maxRestartAttempts")).toInt(5));
    r.cooldownPeriodMs = static_cast<uint32_t>(o.value(QStringLiteral("cooldownPeriodMs")).toInt(5000));
    r.backoffMultiplier = static_cast<uint32_t>(o.value(QStringLiteral("backoffMultiplier")).toInt(2));
    r.maxBackoffMs = static_cast<uint32_t>(o.value(QStringLiteral("maxBackoffMs")).toInt(30000));
    r.enableEscalation = o.value(QStringLiteral("enableEscalation")).toBool(true);
}

static QJsonObject processStartToJson(const SupervisorConfig::ProcessStartConfig& p)
{
    QJsonObject o;
    o[QStringLiteral("startupTimeoutMs")] = static_cast<int>(p.startupTimeoutMs);
    o[QStringLiteral("shutdownTimeoutMs")] = static_cast<int>(p.shutdownTimeoutMs);
    o[QStringLiteral("autoRestart")] = p.autoRestart;
    return o;
}

static void processStartFromJson(const QJsonObject& o, SupervisorConfig::ProcessStartConfig& p)
{
    p.startupTimeoutMs = static_cast<uint32_t>(o.value(QStringLiteral("startupTimeoutMs")).toInt(10000));
    p.shutdownTimeoutMs = static_cast<uint32_t>(o.value(QStringLiteral("shutdownTimeoutMs")).toInt(5000));
    p.autoRestart = o.value(QStringLiteral("autoRestart")).toBool(true);
}

static QJsonObject monitorToJson(const SupervisorConfig::MonitorConfig& m)
{
    QJsonObject o;
    o[QStringLiteral("checkIntervalMs")] = static_cast<int>(m.checkIntervalMs);
    o[QStringLiteral("maxCpuPercent")] = m.maxCpuPercent;
    o[QStringLiteral("maxMemoryPercent")] = m.maxMemoryPercent;
    o[QStringLiteral("maxFileDescriptors")] = static_cast<int>(m.maxFileDescriptors);
    return o;
}

static void monitorFromJson(const QJsonObject& o, SupervisorConfig::MonitorConfig& m)
{
    m.checkIntervalMs = static_cast<uint32_t>(o.value(QStringLiteral("checkIntervalMs")).toInt(5000));
    m.maxCpuPercent = o.value(QStringLiteral("maxCpuPercent")).toDouble(90.0);
    m.maxMemoryPercent = o.value(QStringLiteral("maxMemoryPercent")).toDouble(85.0);
    m.maxFileDescriptors = static_cast<uint32_t>(o.value(QStringLiteral("maxFileDescriptors")).toInt(1024));
}

static QJsonObject identityToJson(const SupervisorConfig::IdentityConfig& id)
{
    QJsonObject o;
    o[QStringLiteral("executableBasename")] = id.executableBasename;
    o[QStringLiteral("lockFileBasename")] = id.lockFileBasename;
    o[QStringLiteral("ipcServerName")] = id.ipcServerName;
    return o;
}

static void identityFromJson(const QJsonObject& o, SupervisorConfig::IdentityConfig& id)
{
    const QString exe = o.value(QStringLiteral("executableBasename")).toString();
    const QString lock = o.value(QStringLiteral("lockFileBasename")).toString();
    const QString ipc = o.value(QStringLiteral("ipcServerName")).toString();
    if (!exe.isEmpty())
        id.executableBasename = exe;
    if (!lock.isEmpty())
        id.lockFileBasename = lock;
    if (!ipc.isEmpty())
        id.ipcServerName = ipc;
}

bool ConfigJsonStore::init(const QString& configDir)
{
    m_configDir = QDir::cleanPath(configDir);
    if (m_configDir.isEmpty()) {
        return false;
    }
    QDir().mkpath(m_configDir);

    if (!QFile::exists(supervisorPath())) {
        if (!writeDefaultSupervisorFile()) {
            Logger_ErrorM("system", "ConfigJsonStore", "Failed to write default supervisor.json");
            return false;
        }
    }
    if (!QFile::exists(processesPath())) {
        if (!writeDefaultProcessesFile()) {
            Logger_ErrorM("system", "ConfigJsonStore", "Failed to write default processes.json");
            return false;
        }
    }
    return true;
}

bool ConfigJsonStore::writeDefaultSupervisorFile() const
{
    SupervisorConfig def;
    def.loadDefaults();
    return saveConfig(def);
}

static QJsonArray defaultProcessJsonArray()
{
    QJsonArray arr;
    auto add = [&arr](const QString& name, int order, bool enabled, int delay,
                      bool windowVisible, const QString& parameter, const QString& processRole = QString()) {
        QJsonObject o;
        o[QStringLiteral("name")] = name;
        o[QStringLiteral("startupOrder")] = order;
        o[QStringLiteral("enabled")] = enabled;
        o[QStringLiteral("startupDelayMs")] = delay;
        o[QStringLiteral("windowVisible")] = windowVisible;
        o[QStringLiteral("parameter")] = parameter;
        if (!processRole.isEmpty())
            o[QStringLiteral("processRole")] = processRole;
        arr.append(o);
    };
    add(QStringLiteral("ecws-master"), 0, true, 0, false, QStringLiteral(""),
        QLatin1String(DaemonProcessRoles::kSelfMaster));
    add(QStringLiteral("ecws-slave"), 1, true, 1000, false, QStringLiteral(""),
        QLatin1String(DaemonProcessRoles::kSelfSlave));
    return arr;
}

bool ConfigJsonStore::writeDefaultProcessesFile() const
{
    QJsonObject root;
    root[QStringLiteral("processes")] = defaultProcessJsonArray();
    QJsonDocument doc(root);
    QSaveFile f(processesPath());
    f.setDirectWriteFallback(true);
    if (!f.open(QIODevice::WriteOnly)) {
        return false;
    }
    if (f.write(doc.toJson(QJsonDocument::Indented)) < 0) {
        return false;
    }
    return f.commit();
}

bool ConfigJsonStore::loadConfig(SupervisorConfig& config) const
{
    QFile f(supervisorPath());
    if (!f.open(QIODevice::ReadOnly)) {
        Logger_WarnM("system", "ConfigJsonStore", "Cannot open %s", qPrintable(supervisorPath()));
        return false;
    }
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject()) {
        return false;
    }
    const QJsonObject root = doc.object();
    heartbeatFromJson(root.value(QStringLiteral("heartbeat")).toObject(), config.heartbeat());
    recoveryFromJson(root.value(QStringLiteral("recovery")).toObject(), config.recovery());
    processStartFromJson(root.value(QStringLiteral("processStart")).toObject(), config.processStart());
    monitorFromJson(root.value(QStringLiteral("monitor")).toObject(), config.monitor());
    identityFromJson(root.value(QStringLiteral("identity")).toObject(), config.identity());
    return true;
}

bool ConfigJsonStore::saveConfig(const SupervisorConfig& config) const
{
    QJsonObject root;
    root[QStringLiteral("heartbeat")] = heartbeatToJson(config.heartbeat());
    root[QStringLiteral("recovery")] = recoveryToJson(config.recovery());
    root[QStringLiteral("processStart")] = processStartToJson(config.processStart());
    root[QStringLiteral("monitor")] = monitorToJson(config.monitor());
    root[QStringLiteral("identity")] = identityToJson(config.identity());
    QJsonDocument doc(root);
    QSaveFile f(supervisorPath());
    f.setDirectWriteFallback(true);
    if (!f.open(QIODevice::WriteOnly)) {
        return false;
    }
    if (f.write(doc.toJson(QJsonDocument::Indented)) < 0) {
        return false;
    }
    return f.commit();
}

bool ConfigJsonStore::loadProcessConfigs(QList<ProcessConfigDef>& configs) const
{
    QFile f(processesPath());
    if (!f.open(QIODevice::ReadOnly)) {
        return false;
    }
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject()) {
        return false;
    }
    const QJsonArray arr = doc.object().value(QStringLiteral("processes")).toArray();
    configs.clear();
    for (const QJsonValue& v : arr) {
        if (!v.isObject()) {
            continue;
        }
        const QJsonObject o = v.toObject();
        ProcessConfigDef pc;
        pc.name = o.value(QStringLiteral("name")).toString();
        pc.startupOrder = o.value(QStringLiteral("startupOrder")).toInt();
        pc.enabled = o.value(QStringLiteral("enabled")).toBool(true);
        pc.startupDelayMs = o.value(QStringLiteral("startupDelayMs")).toInt();
        pc.parameter = o.value(QStringLiteral("parameter")).toString();
        pc.windowVisible = o.value(QStringLiteral("windowVisible")).toBool(true);

        if (pc.parameter.contains(QStringLiteral("Icpms."))) {
            pc.parameter.replace(QStringLiteral("Icpms."), QStringLiteral("ec."));
        }

        const QJsonArray depArr = o.value(QStringLiteral("dependsOn")).toArray();
        for (const QJsonValue& dv : depArr) {
            const QString ds = dv.toString();
            if (!ds.isEmpty())
                pc.dependsOn.append(ds);
        }
        pc.processRole = o.value(QStringLiteral("processRole")).toString();
        const QJsonArray aliasArr = o.value(QStringLiteral("ipcAliases")).toArray();
        for (const QJsonValue& av : aliasArr) {
            const QString as = av.toString();
            if (!as.isEmpty())
                pc.ipcAliases.append(as);
        }
        configs.append(pc);
    }
    return true;
}

bool ConfigJsonStore::saveProcessConfigs(const QList<ProcessConfigDef>& configs) const
{
    QJsonArray arr;
    for (const ProcessConfigDef& pc : configs) {
        QJsonObject o;
        o[QStringLiteral("name")] = pc.name;
        o[QStringLiteral("startupOrder")] = pc.startupOrder;
        o[QStringLiteral("enabled")] = pc.enabled;
        o[QStringLiteral("startupDelayMs")] = pc.startupDelayMs;
        o[QStringLiteral("parameter")] = pc.parameter;
        o[QStringLiteral("windowVisible")] = pc.windowVisible;
        if (!pc.dependsOn.isEmpty()) {
            QJsonArray depJson;
            for (const QString& d : pc.dependsOn)
                depJson.append(d);
            o[QStringLiteral("dependsOn")] = depJson;
        }
        if (!pc.processRole.isEmpty())
            o[QStringLiteral("processRole")] = pc.processRole;
        if (!pc.ipcAliases.isEmpty()) {
            QJsonArray aliasJson;
            for (const QString& a : pc.ipcAliases)
                aliasJson.append(a);
            o[QStringLiteral("ipcAliases")] = aliasJson;
        }
        arr.append(o);
    }
    QJsonObject root;
    root[QStringLiteral("processes")] = arr;
    QJsonDocument doc(root);
    QSaveFile f(processesPath());
    f.setDirectWriteFallback(true);
    if (!f.open(QIODevice::WriteOnly)) {
        return false;
    }
    if (f.write(doc.toJson(QJsonDocument::Indented)) < 0) {
        return false;
    }
    return f.commit();
}
