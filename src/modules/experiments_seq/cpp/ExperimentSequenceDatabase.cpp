#include "ExperimentSequenceDatabase.h"

#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QStandardPaths>
#include <QtCore/QVariantMap>
#include <QtSql/QSqlDatabase>
#include <QtSql/QSqlError>
#include <QtSql/QSqlQuery>

namespace Ms {

namespace {

QVariant jsonParseText(const QString &text)
{
    if (text.trimmed().isEmpty())
        return {};
    const auto doc = QJsonDocument::fromJson(text.toUtf8());
    if (doc.isObject())
        return doc.object().toVariantMap();
    if (doc.isArray())
        return doc.array().toVariantList();
    return {};
}

QVariantMap mapSequenceRow(QSqlQuery &query)
{
    const auto parameters = jsonParseText(query.value(QStringLiteral("parameters_json")).toString());
    const auto createdAt = query.value(QStringLiteral("gmt_created")).toString().left(10);

    QVariantMap seq;
    seq.insert(QStringLiteral("id"), query.value(QStringLiteral("sequence_uid")));
    seq.insert(QStringLiteral("name"), query.value(QStringLiteral("sequence_name")));
    seq.insert(QStringLiteral("channelId"), query.value(QStringLiteral("channel_index")));
    seq.insert(QStringLiteral("isLocked"), query.value(QStringLiteral("is_locked")).toInt() == 1);
    seq.insert(QStringLiteral("isRunning"), query.value(QStringLiteral("is_running")).toInt() == 1);
    seq.insert(QStringLiteral("createdAt"),
               createdAt.isEmpty() ? query.value(QStringLiteral("gmt_created")) : createdAt);
    if (parameters.metaType().id() == QMetaType::QVariantMap)
        seq.insert(QStringLiteral("parameters"), parameters);
    return seq;
}

QVariantMap mapStepRow(QSqlQuery &query)
{
    QVariantMap step;
    step.insert(QStringLiteral("id"), query.value(QStringLiteral("step_uid")));
    step.insert(QStringLiteral("ns"), query.value(QStringLiteral("step_ns")));
    step.insert(QStringLiteral("type"), query.value(QStringLiteral("step_type")));
    step.insert(QStringLiteral("name"), query.value(QStringLiteral("step_name")));

    const auto methodRef = query.value(QStringLiteral("method_ref")).toString();
    if (!methodRef.isEmpty())
        step.insert(QStringLiteral("methodId"), methodRef);

    const auto config = jsonParseText(query.value(QStringLiteral("config_json")).toString());
    if (config.metaType().id() == QMetaType::QVariantMap)
        step.insert(QStringLiteral("config"), config);

    return step;
}

} // namespace

QString ExperimentSequenceDatabase::jsonCompact(const QVariant &value)
{
    if (!value.isValid() || value.isNull())
        return {};
    if (value.metaType().id() == QMetaType::QString)
        return value.toString();
    return QString::fromUtf8(QJsonDocument::fromVariant(value).toJson(QJsonDocument::Compact));
}

QVariant ExperimentSequenceDatabase::jsonParse(const QString &text)
{
    if (text.trimmed().isEmpty())
        return {};
    const auto doc = QJsonDocument::fromJson(text.toUtf8());
    if (doc.isObject())
        return doc.object().toVariantMap();
    if (doc.isArray())
        return doc.array().toVariantList();
    return {};
}

bool ExperimentSequenceDatabase::openUserDatabase(const QString &bundleDbPath)
{
    m_lastError.clear();
    if (!QFile::exists(bundleDbPath)) {
        m_lastError = QStringLiteral("Bundle database not found: %1").arg(bundleDbPath);
        return false;
    }

    const QString configDir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    if (configDir.isEmpty()) {
        m_lastError = QStringLiteral("No writable application config directory");
        return false;
    }

    const QString userDir = QDir(configDir).filePath(QStringLiteral("experiments_seq"));
    if (!QDir().mkpath(userDir)) {
        m_lastError = QStringLiteral("Cannot create user database directory: %1").arg(userDir);
        return false;
    }

    const QString userDbPath = QDir(userDir).filePath(QStringLiteral("experiments_seq.db"));
    if (!QFile::exists(userDbPath)) {
        if (!QFile::copy(bundleDbPath, userDbPath)) {
            m_lastError = QStringLiteral("Cannot copy database to: %1").arg(userDbPath);
            return false;
        }
    }

    if (m_connectionName.isEmpty())
        m_connectionName = QStringLiteral("experiments_seq_%1").arg(quintptr(this));

    if (QSqlDatabase::contains(m_connectionName))
        QSqlDatabase::removeDatabase(m_connectionName);

    QSqlDatabase db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), m_connectionName);
    db.setDatabaseName(userDbPath);
    if (!db.open()) {
        m_lastError = db.lastError().text();
        return false;
    }

    QSqlQuery(db).exec(QStringLiteral("PRAGMA foreign_keys = ON;"));
    m_dbPath = userDbPath;
    return true;
}

bool ExperimentSequenceDatabase::isOpen() const
{
    if (m_connectionName.isEmpty() || !QSqlDatabase::contains(m_connectionName))
        return false;
    return QSqlDatabase::database(m_connectionName).isOpen();
}

QString ExperimentSequenceDatabase::lastError() const
{
    return m_lastError;
}

QString ExperimentSequenceDatabase::dbPath() const
{
    return m_dbPath;
}

bool ExperimentSequenceDatabase::execSql(const QString &sql, const QVariantMap &binds)
{
    if (!isOpen()) {
        m_lastError = QStringLiteral("Database is not open");
        return false;
    }

    QSqlQuery query(QSqlDatabase::database(m_connectionName));
    if (!query.prepare(sql)) {
        m_lastError = query.lastError().text();
        return false;
    }

    for (auto it = binds.cbegin(); it != binds.cend(); ++it)
        query.bindValue(QStringLiteral(":") + it.key(), it.value());

    if (!query.exec()) {
        m_lastError = query.lastError().text();
        return false;
    }
    return true;
}

bool ExperimentSequenceDatabase::loadWorkspace(int *activeChannelOut,
                                               QHash<int, QString> *selectedSequenceIdsOut,
                                               int *totalChannelsOut,
                                               int *availableChannelsOut,
                                               QString *deviceSerialOut,
                                               QString *deviceNameOut) const
{
    if (!isOpen())
        return false;

    QSqlQuery query(QSqlDatabase::database(m_connectionName));
    query.prepare(QStringLiteral(
        "SELECT active_channel_index, selection_json, total_channels, available_channels, "
        "device_serial, device_name "
        "FROM exp_sequence_workspace WHERE owner_user_id = :owner LIMIT 1"));
    query.bindValue(QStringLiteral(":owner"), QString::fromUtf8(kDefaultUserId));
    if (!query.exec() || !query.next())
        return false;

    if (activeChannelOut)
        *activeChannelOut = query.value(0).toInt();
    if (totalChannelsOut)
        *totalChannelsOut = qMax(1, query.value(2).toInt());
    if (availableChannelsOut)
        *availableChannelsOut = qMax(1, query.value(3).toInt());
    if (deviceSerialOut)
        *deviceSerialOut = query.value(4).toString();
    if (deviceNameOut)
        *deviceNameOut = query.value(5).toString();

    if (selectedSequenceIdsOut) {
        selectedSequenceIdsOut->clear();
        const auto selectionObj = QJsonDocument::fromJson(query.value(1).toString().toUtf8()).object();
        for (auto it = selectionObj.begin(); it != selectionObj.end(); ++it) {
            bool ok = false;
            const int channel = it.key().toInt(&ok);
            if (ok)
                (*selectedSequenceIdsOut)[channel] = it.value().toString();
        }
    }
    return true;
}

bool ExperimentSequenceDatabase::saveWorkspace(int activeChannel,
                                               const QHash<int, QString> &selectedSequenceIds,
                                               int totalChannels,
                                               int availableChannels,
                                               const QString &deviceSerial,
                                               const QString &deviceName)
{
    QJsonObject selectionObj;
    for (auto it = selectedSequenceIds.cbegin(); it != selectedSequenceIds.cend(); ++it)
        selectionObj.insert(QString::number(it.key()), it.value());

    return execSql(QStringLiteral(
                       "INSERT INTO exp_sequence_workspace ("
                       "owner_user_id, active_channel_index, device_serial, device_name, "
                       "total_channels, available_channels, selection_json, modifier"
                       ") VALUES ("
                       ":owner, :active_channel, :device_serial, :device_name, "
                       ":total_channels, :available_channels, :selection_json, :modifier"
                       ") ON CONFLICT(owner_user_id) DO UPDATE SET "
                       "active_channel_index = excluded.active_channel_index, "
                       "device_serial = excluded.device_serial, "
                       "device_name = excluded.device_name, "
                       "total_channels = excluded.total_channels, "
                       "available_channels = excluded.available_channels, "
                       "selection_json = excluded.selection_json, "
                       "modifier = excluded.modifier, "
                       "gmt_modified = datetime('now', 'localtime')"),
                   {
                       {QStringLiteral("owner"), QString::fromUtf8(kDefaultUserId)},
                       {QStringLiteral("active_channel"), activeChannel},
                       {QStringLiteral("device_serial"), deviceSerial},
                       {QStringLiteral("device_name"), deviceName},
                       {QStringLiteral("total_channels"), totalChannels},
                       {QStringLiteral("available_channels"), availableChannels},
                       {QStringLiteral("selection_json"),
                        QString::fromUtf8(QJsonDocument(selectionObj).toJson(QJsonDocument::Compact))},
                       {QStringLiteral("modifier"), QString::fromUtf8(kDefaultUserId)},
                   });
}

QHash<int, QVariantList> ExperimentSequenceDatabase::loadChannelSequences() const
{
    QHash<int, QVariantList> channels;
    if (!isOpen())
        return channels;

    QSqlQuery seqQuery(QSqlDatabase::database(m_connectionName));
    seqQuery.exec(QStringLiteral(
        "SELECT id, sequence_uid, sequence_name, channel_index, is_locked, is_running, "
        "parameters_json, gmt_created "
        "FROM exp_sequence WHERE is_deleted = 0 "
        "ORDER BY channel_index ASC, sort_no ASC, id ASC"));

    QHash<QString, QVariantMap> sequencesByUid;
    QHash<QString, int> dbIdByUid;
    while (seqQuery.next()) {
        const auto uid = seqQuery.value(QStringLiteral("sequence_uid")).toString();
        dbIdByUid.insert(uid, seqQuery.value(QStringLiteral("id")).toInt());
        auto seq = mapSequenceRow(seqQuery);
        seq.insert(QStringLiteral("steps"), QVariantList{});
        sequencesByUid.insert(uid, seq);
    }

    QSqlQuery stepQuery(QSqlDatabase::database(m_connectionName));
    stepQuery.exec(QStringLiteral(
        "SELECT st.sequence_id, st.step_uid, st.step_ns, st.step_type, st.step_name, "
        "st.method_ref, st.config_json "
        "FROM exp_sequence_step st "
        "JOIN exp_sequence s ON s.id = st.sequence_id "
        "WHERE st.is_deleted = 0 AND s.is_deleted = 0 "
        "ORDER BY st.sequence_id ASC, st.step_ns ASC, st.sort_no ASC"));

    QHash<int, QString> uidByDbId;
    for (auto it = dbIdByUid.cbegin(); it != dbIdByUid.cend(); ++it)
        uidByDbId.insert(it.value(), it.key());

    while (stepQuery.next()) {
        const auto sequenceId = stepQuery.value(QStringLiteral("sequence_id")).toInt();
        const auto uid = uidByDbId.value(sequenceId);
        if (uid.isEmpty() || !sequencesByUid.contains(uid))
            continue;
        auto seq = sequencesByUid.value(uid);
        auto steps = seq.value(QStringLiteral("steps")).toList();
        steps.append(mapStepRow(stepQuery));
        seq.insert(QStringLiteral("steps"), steps);
        sequencesByUid.insert(uid, seq);
    }

    for (auto it = sequencesByUid.cbegin(); it != sequencesByUid.cend(); ++it) {
        const auto seq = it.value();
        const int channel = seq.value(QStringLiteral("channelId")).toInt();
        channels[channel].append(seq);
    }
    return channels;
}

bool ExperimentSequenceDatabase::upsertSequence(const QVariantMap &sequence)
{
    if (!isOpen())
        return false;

    const auto uid = sequence.value(QStringLiteral("id")).toString().trimmed();
    if (uid.isEmpty()) {
        m_lastError = QStringLiteral("Sequence id is empty");
        return false;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    if (!db.transaction()) {
        m_lastError = db.lastError().text();
        return false;
    }

    const bool locked = sequence.value(QStringLiteral("isLocked")).toBool();
    const bool running = sequence.value(QStringLiteral("isRunning")).toBool();
    QString status = QStringLiteral("draft");
    if (running)
        status = QStringLiteral("running");
    else if (locked)
        status = QStringLiteral("locked");

    QSqlQuery upsert(db);
    upsert.prepare(QStringLiteral(
        "INSERT INTO exp_sequence ("
        "sequence_uid, sequence_name, device_serial, channel_index, is_locked, is_running, "
        "sequence_status, parameters_json, sort_no, creator, modifier, is_deleted"
        ") VALUES ("
        ":uid, :name, :device_serial, :channel_index, :is_locked, :is_running, "
        ":status, :parameters_json, :sort_no, :creator, :modifier, 0"
        ") ON CONFLICT(sequence_uid) DO UPDATE SET "
        "sequence_name = excluded.sequence_name, "
        "device_serial = excluded.device_serial, "
        "channel_index = excluded.channel_index, "
        "is_locked = excluded.is_locked, "
        "is_running = excluded.is_running, "
        "sequence_status = excluded.sequence_status, "
        "parameters_json = excluded.parameters_json, "
        "sort_no = excluded.sort_no, "
        "modifier = excluded.modifier, "
        "gmt_modified = datetime('now', 'localtime'), "
        "is_deleted = 0"));
    upsert.bindValue(QStringLiteral(":uid"), uid);
    upsert.bindValue(QStringLiteral(":name"), sequence.value(QStringLiteral("name")));
    upsert.bindValue(QStringLiteral(":device_serial"), sequence.value(QStringLiteral("deviceSerial")));
    upsert.bindValue(QStringLiteral(":channel_index"), sequence.value(QStringLiteral("channelId")));
    upsert.bindValue(QStringLiteral(":is_locked"), locked ? 1 : 0);
    upsert.bindValue(QStringLiteral(":is_running"), running ? 1 : 0);
    upsert.bindValue(QStringLiteral(":status"), status);
    upsert.bindValue(QStringLiteral(":parameters_json"),
                     jsonCompact(sequence.value(QStringLiteral("parameters"))));
    upsert.bindValue(QStringLiteral(":sort_no"), sequence.value(QStringLiteral("sortNo"), 0));
    upsert.bindValue(QStringLiteral(":creator"), QString::fromUtf8(kDefaultUserId));
    upsert.bindValue(QStringLiteral(":modifier"), QString::fromUtf8(kDefaultUserId));
    if (!upsert.exec()) {
        m_lastError = upsert.lastError().text();
        db.rollback();
        return false;
    }

    QSqlQuery idQuery(db);
    idQuery.prepare(QStringLiteral("SELECT id FROM exp_sequence WHERE sequence_uid = :uid AND is_deleted = 0"));
    idQuery.bindValue(QStringLiteral(":uid"), uid);
    if (!idQuery.exec() || !idQuery.next()) {
        m_lastError = idQuery.lastError().text();
        db.rollback();
        return false;
    }
    const int sequenceDbId = idQuery.value(0).toInt();

    QSqlQuery deleteSteps(db);
    deleteSteps.prepare(QStringLiteral(
        "UPDATE exp_sequence_step SET is_deleted = 1, modifier = :modifier, "
        "gmt_modified = datetime('now', 'localtime') WHERE sequence_id = :sequence_id"));
    deleteSteps.bindValue(QStringLiteral(":modifier"), QString::fromUtf8(kDefaultUserId));
    deleteSteps.bindValue(QStringLiteral(":sequence_id"), sequenceDbId);
    if (!deleteSteps.exec()) {
        m_lastError = deleteSteps.lastError().text();
        db.rollback();
        return false;
    }

    const auto steps = sequence.value(QStringLiteral("steps")).toList();
    for (int i = 0; i < steps.size(); ++i) {
        const auto step = steps.at(i).toMap();
        QSqlQuery insertStep(db);
        insertStep.prepare(QStringLiteral(
            "INSERT INTO exp_sequence_step ("
            "sequence_id, step_uid, step_ns, step_type, step_name, method_ref, config_json, sort_no, "
            "creator, modifier, is_deleted"
            ") VALUES ("
            ":sequence_id, :step_uid, :step_ns, :step_type, :step_name, :method_ref, :config_json, :sort_no, "
            ":creator, :modifier, 0) "
            "ON CONFLICT(sequence_id, step_uid) DO UPDATE SET "
            "step_ns = excluded.step_ns, "
            "step_type = excluded.step_type, "
            "step_name = excluded.step_name, "
            "method_ref = excluded.method_ref, "
            "config_json = excluded.config_json, "
            "sort_no = excluded.sort_no, "
            "modifier = excluded.modifier, "
            "is_deleted = 0, "
            "gmt_modified = datetime('now', 'localtime')"));
        insertStep.bindValue(QStringLiteral(":sequence_id"), sequenceDbId);
        insertStep.bindValue(QStringLiteral(":step_uid"), step.value(QStringLiteral("id")));
        insertStep.bindValue(QStringLiteral(":step_ns"), step.value(QStringLiteral("ns"), i));
        insertStep.bindValue(QStringLiteral(":step_type"), step.value(QStringLiteral("type")));
        insertStep.bindValue(QStringLiteral(":step_name"), step.value(QStringLiteral("name")));
        insertStep.bindValue(QStringLiteral(":method_ref"), step.value(QStringLiteral("methodId")));
        insertStep.bindValue(QStringLiteral(":config_json"), jsonCompact(step.value(QStringLiteral("config"))));
        insertStep.bindValue(QStringLiteral(":sort_no"), (i + 1) * 10);
        insertStep.bindValue(QStringLiteral(":creator"), QString::fromUtf8(kDefaultUserId));
        insertStep.bindValue(QStringLiteral(":modifier"), QString::fromUtf8(kDefaultUserId));
        if (!insertStep.exec()) {
            m_lastError = insertStep.lastError().text();
            db.rollback();
            return false;
        }
    }

    if (!db.commit()) {
        m_lastError = db.lastError().text();
        return false;
    }
    return true;
}

bool ExperimentSequenceDatabase::softDeleteSequence(const QString &sequenceUid)
{
    return execSql(QStringLiteral(
                       "UPDATE exp_sequence SET is_deleted = 1, modifier = :modifier, "
                       "gmt_modified = datetime('now', 'localtime') "
                       "WHERE sequence_uid = :uid"),
                   {
                       {QStringLiteral("uid"), sequenceUid},
                       {QStringLiteral("modifier"), QString::fromUtf8(kDefaultUserId)},
                   });
}

} // namespace Ms
