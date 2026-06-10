#include "MethodLibraryDatabase.h"
#include "MethodJsonLogic.h"

#include <QtCore/QDir>
#include <QtCore/QFile>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QJsonParseError>
#include <QtCore/QJsonValue>
#include <QtCore/QRegularExpression>
#include <QtCore/QStandardPaths>
#include <QtCore/QVariantMap>
#include <QtSql/QSqlDatabase>
#include <QtSql/QSqlError>
#include <QtSql/QSqlQuery>

namespace Ms {

namespace {

QString effectiveRangeText(const QString &docRange, const QVariant &minVar, const QVariant &maxVar)
{
    if (!docRange.trimmed().isEmpty())
        return docRange.trimmed();
    if (minVar.isNull() || maxVar.isNull() || !minVar.isValid() || !maxVar.isValid())
        return {};
    return QString::number(minVar.toDouble(), 'g', 12) + QStringLiteral(" - ")
           + QString::number(maxVar.toDouble(), 'g', 12);
}

QVariantMap mapMethodCardRow(QSqlQuery &q)
{
    const auto methodCode = q.value(1).toString();
    const auto diagramId = methodCode.trimmed().toLower().replace(QLatin1Char('-'),
                                                                  QLatin1Char('_'));

    QVariantMap row;
    row.insert(QStringLiteral("id"), q.value(0).toString());
    row.insert(QStringLiteral("methodCode"), methodCode);
    row.insert(QStringLiteral("name"), q.value(2).toString());
    row.insert(QStringLiteral("nameEn"), q.value(3).toString());
    row.insert(QStringLiteral("category"), q.value(4).toString());
    row.insert(QStringLiteral("type"), q.value(5).toString());
    row.insert(QStringLiteral("description"), q.value(6).toString());
    row.insert(QStringLiteral("parameters"), q.value(7).toInt());
    row.insert(QStringLiteral("icon"), q.value(8).toString());
    row.insert(QStringLiteral("diagramId"), diagramId);

    const auto createdBy = q.value(9).toString();
    if (!createdBy.isEmpty())
        row.insert(QStringLiteral("createdBy"), createdBy);

    const auto lastModified = q.value(10).toString();
    if (!lastModified.isEmpty())
        row.insert(QStringLiteral("lastModified"), lastModified);

    return row;
}

} // namespace

bool MethodLibraryDatabase::openUserDatabase(const QString &bundleDbPath)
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

    const QString userDir = QDir(configDir).filePath(QStringLiteral("method_library"));
    if (!QDir().mkpath(userDir)) {
        m_lastError = QStringLiteral("Cannot create user database directory: %1").arg(userDir);
        return false;
    }

    const QString userDbPath = QDir(userDir).filePath(QStringLiteral("method_library.db"));
    if (!QFile::exists(userDbPath)) {
        if (!QFile::copy(bundleDbPath, userDbPath)) {
            m_lastError = QStringLiteral("Cannot copy database to: %1").arg(userDbPath);
            return false;
        }
    }

    if (m_connectionName.isEmpty())
        m_connectionName = QStringLiteral("method_library_%1").arg(quintptr(this));

    if (QSqlDatabase::contains(m_connectionName))
        QSqlDatabase::removeDatabase(m_connectionName);

    QSqlDatabase db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), m_connectionName);
    db.setDatabaseName(userDbPath);
    if (!db.open()) {
        m_lastError = db.lastError().text();
        return false;
    }

    m_dbPath = userDbPath;
    return true;
}

bool MethodLibraryDatabase::isOpen() const
{
    if (m_connectionName.isEmpty() || !QSqlDatabase::contains(m_connectionName))
        return false;
    return QSqlDatabase::database(m_connectionName).isOpen();
}

QString MethodLibraryDatabase::lastError() const
{
    return m_lastError;
}

QString MethodLibraryDatabase::dbPath() const
{
    return m_dbPath;
}

QString MethodLibraryDatabase::methodCodeForUid(const QString &methodUid) const
{
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return {};

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT method_code FROM v_ec_method WHERE method_uid = :uid LIMIT 1"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    if (!q.exec() || !q.next())
        return {};
    return q.value(0).toString();
}

QString MethodLibraryDatabase::methodCodeForUserUid(const QString &methodUid) const
{
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return {};

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT COALESCE(sm.method_code, 'CUSTOM') "
        "FROM ec_user_method u "
        "LEFT JOIN ec_method sm ON u.source_method_id = sm.id "
        "WHERE u.method_uid = :uid AND u.is_deleted = 0 LIMIT 1"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    if (!q.exec() || !q.next())
        return {};
    return q.value(0).toString();
}

qint64 MethodLibraryDatabase::systemMethodIdForUid(const QString &methodUid) const
{
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return 0;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT id FROM ec_method WHERE method_uid = :uid AND is_deleted = 0 LIMIT 1"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    if (!q.exec() || !q.next())
        return 0;
    return q.value(0).toLongLong();
}

qint64 MethodLibraryDatabase::systemMethodIdForCode(const QString &methodCode) const
{
    if (!isOpen() || methodCode.trimmed().isEmpty())
        return 0;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT id FROM ec_method WHERE method_code = :code AND is_deleted = 0 LIMIT 1"));
    q.bindValue(QStringLiteral(":code"), methodCode.trimmed().toUpper());
    if (!q.exec() || !q.next())
        return 0;
    return q.value(0).toLongLong();
}

qint64 MethodLibraryDatabase::userMethodSourceIdForUid(const QString &methodUid) const
{
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return 0;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT source_method_id FROM ec_user_method "
        "WHERE method_uid = :uid AND is_deleted = 0 LIMIT 1"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    if (!q.exec() || !q.next())
        return 0;
    return q.value(0).toLongLong();
}

bool MethodLibraryDatabase::userMethodExists(const QString &methodUid) const
{
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return false;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT 1 FROM ec_user_method WHERE method_uid = :uid AND is_deleted = 0 LIMIT 1"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    return q.exec() && q.next();
}

QVariantList MethodLibraryDatabase::loadSystemMethodCards() const
{
    QVariantList out;
    if (!isOpen())
        return out;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    if (!q.exec(QStringLiteral(
            "SELECT id, method_code, name, nameEn, category, type, description, "
            "parameters, icon, createdBy, lastModified "
            "FROM v_method_library_card "
            "WHERE type = 'system' AND (status IS NULL OR status = 1) "
            "ORDER BY sort_no ASC")))
        return out;

    while (q.next())
        out.push_back(mapMethodCardRow(q));
    return out;
}

QVariantList MethodLibraryDatabase::loadCustomMethodCards(const QString &ownerUserId) const
{
    QVariantList out;
    if (!isOpen())
        return out;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT c.id, c.method_code, c.name, c.nameEn, c.category, c.type, c.description, "
        "c.parameters, c.icon, c.createdBy, c.lastModified "
        "FROM v_method_library_card c "
        "JOIN ec_user_method u ON u.method_uid = c.id "
        "WHERE c.type = 'custom' AND u.is_deleted = 0 AND u.owner_user_id = :owner "
        "ORDER BY c.sort_no ASC"));
    q.bindValue(QStringLiteral(":owner"), ownerUserId);
    if (!q.exec())
        return out;

    while (q.next())
        out.push_back(mapMethodCardRow(q));
    return out;
}

QStringList MethodLibraryDatabase::loadFavorites(const QString &userId) const
{
    QStringList out;
    if (!isOpen())
        return out;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT method_ref FROM ec_user_method_favorite "
        "WHERE user_id = :uid AND is_deleted = 0 "
        "ORDER BY sort_no ASC, id ASC"));
    q.bindValue(QStringLiteral(":uid"), userId);
    if (!q.exec())
        return out;

    while (q.next())
        out.append(q.value(0).toString());
    return out;
}

bool MethodLibraryDatabase::insertUserMethod(const QString &methodUid,
                                             const QString &nameCn,
                                             const QString &nameEn,
                                             const QString &description,
                                             const int paramCount,
                                             const qint64 sourceMethodId,
                                             const QString &creator,
                                             const QString &ownerUserId)
{
    if (!isOpen() || methodUid.trimmed().isEmpty() || nameCn.trimmed().isEmpty())
        return false;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "INSERT INTO ec_user_method ("
        "method_uid, method_name_cn, method_name_en, category_code, category_name, "
        "source_method_id, description, icon, param_count, owner_user_id, "
        "creator, modifier) "
        "VALUES ("
        ":uid, :name_cn, :name_en, 'custom', '自定义', "
        ":source_id, :description, 'star', :param_count, :owner, "
        ":creator, :creator)"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    q.bindValue(QStringLiteral(":name_cn"), nameCn.trimmed());
    q.bindValue(QStringLiteral(":name_en"), nameEn.trimmed());
    q.bindValue(QStringLiteral(":source_id"), sourceMethodId > 0 ? QVariant(sourceMethodId) : QVariant());
    q.bindValue(QStringLiteral(":description"), description);
    q.bindValue(QStringLiteral(":param_count"), paramCount);
    q.bindValue(QStringLiteral(":owner"), ownerUserId);
    q.bindValue(QStringLiteral(":creator"), creator);
    if (!q.exec()) {
        m_lastError = q.lastError().text();
        return false;
    }
    return true;
}

bool MethodLibraryDatabase::softDeleteUserMethod(const QString &methodUid,
                                                 const QString &ownerUserId)
{
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return false;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "UPDATE ec_user_method SET is_deleted = 1, modifier = 'user' "
        "WHERE method_uid = :uid AND owner_user_id = :owner AND is_deleted = 0"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    q.bindValue(QStringLiteral(":owner"), ownerUserId);
    if (!q.exec()) {
        m_lastError = q.lastError().text();
        return false;
    }
    return q.numRowsAffected() > 0;
}

bool MethodLibraryDatabase::setFavorite(const QString &methodRef,
                                        const bool favorited,
                                        const QString &userId)
{
    if (!isOpen() || methodRef.trimmed().isEmpty())
        return false;

    const auto ref = methodRef.trimmed();
    const auto kind = ref.startsWith(QStringLiteral("USR-"), Qt::CaseInsensitive)
                          ? QStringLiteral("custom")
                          : QStringLiteral("system");

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    if (favorited) {
        q.prepare(QStringLiteral(
            "INSERT INTO ec_user_method_favorite (user_id, method_ref, method_kind, creator, modifier, is_deleted) "
            "VALUES (:uid, :ref, :kind, 'user', 'user', 0) "
            "ON CONFLICT(user_id, method_ref) DO UPDATE SET "
            "is_deleted = 0, method_kind = excluded.method_kind, modifier = 'user'"));
        q.bindValue(QStringLiteral(":uid"), userId);
        q.bindValue(QStringLiteral(":ref"), ref);
        q.bindValue(QStringLiteral(":kind"), kind);
    } else {
        q.prepare(QStringLiteral(
            "UPDATE ec_user_method_favorite SET is_deleted = 1, modifier = 'user' "
            "WHERE user_id = :uid AND method_ref = :ref"));
        q.bindValue(QStringLiteral(":uid"), userId);
        q.bindValue(QStringLiteral(":ref"), ref);
    }

    if (!q.exec()) {
        m_lastError = q.lastError().text();
        return false;
    }
    return true;
}

QString MethodLibraryDatabase::formatParamName(const QString &nameCn, const QString &suffix)
{
    if (suffix.trimmed().isEmpty())
        return nameCn;
    return nameCn + QStringLiteral(" (") + suffix + QStringLiteral(")");
}

QString MethodLibraryDatabase::uiTypeForParam(const QString &dataType,
                                             const QString &uiComponent,
                                             const int optionCount)
{
    const auto type = dataType.trimmed().toLower();
    const auto component = uiComponent.trimmed().toLower();
    if (type == QStringLiteral("bool") || component == QStringLiteral("switch"))
        return QStringLiteral("checkbox");
    if (type == QStringLiteral("enum") || component == QStringLiteral("radio")
        || component == QStringLiteral("select") || optionCount > 0)
        return QStringLiteral("select");
    return QStringLiteral("number");
}

QVariant MethodLibraryDatabase::parseDefaultValue(const QString &uiType,
                                                  const QString &dataType,
                                                  const QString &defaultText,
                                                  const QVariantList &options)
{
    if (uiType == QStringLiteral("checkbox"))
        return defaultText == QStringLiteral("1") || defaultText.compare(QStringLiteral("true"),
                                                                         Qt::CaseInsensitive) == 0;

    if (uiType == QStringLiteral("select")) {
        for (const auto &entry : options) {
            const auto map = entry.toMap();
            const auto value = map.value(QStringLiteral("value")).toString();
            const auto label = map.value(QStringLiteral("label")).toString();
            if (map.value(QStringLiteral("isDefault")).toBool()
                || value.compare(defaultText, Qt::CaseInsensitive) == 0)
                return label;
        }
        if (!options.isEmpty())
            return options.first().toMap().value(QStringLiteral("label"));
        return defaultText;
    }

    if (dataType == QStringLiteral("int"))
        return defaultText.toInt();
    if (dataType == QStringLiteral("decimal"))
        return defaultText.toDouble();
    return defaultText;
}

QVariantList MethodLibraryDatabase::loadParameterConfig(const QString &methodCode) const
{
    QVariantList out;
    if (!isOpen() || methodCode.trimmed().isEmpty())
        return out;

    const auto code = methodCode.trimmed().toUpper();
    if (code == QStringLiteral("CUSTOM"))
        return out;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT method_param_id, param_code, param_name_cn, data_type, ui_component, "
        "suffix_text, doc_range_raw, doc_desc_raw, default_value_text, is_editable, "
        "validate_message, method_min, method_max, validate_regex, is_required "
        "FROM v_method_param_detail "
        "WHERE method_code = :code AND is_visible = 1 "
        "ORDER BY display_order ASC, method_param_id ASC"));
    q.bindValue(QStringLiteral(":code"), code);
    if (!q.exec())
        return out;

    QSqlQuery optQ(QSqlDatabase::database(m_connectionName));
    optQ.prepare(QStringLiteral(
        "SELECT option_value, option_label, is_default "
        "FROM v_ec_param_option "
        "WHERE method_param_id = :id AND is_enabled = 1 "
        "ORDER BY option_order ASC, id ASC"));

    while (q.next()) {
        const auto methodParamId = q.value(0).toLongLong();
        const auto paramCode = q.value(1).toString();
        const auto dataType = q.value(3).toString();
        const auto uiComponent = q.value(4).toString();
        const auto suffix = q.value(5).toString();
        const auto rangeText = effectiveRangeText(q.value(6).toString(), q.value(11), q.value(12));
        const auto descText = q.value(7).toString();
        const auto defaultText = q.value(8).toString();
        const auto validateMessage = q.value(10).toString();
        const auto validateRegex = q.value(13).toString();
        const auto isRequired = q.value(14).toInt() == 1;

        QVariantList options;
        QStringList optionLabels;
        optQ.bindValue(QStringLiteral(":id"), methodParamId);
        if (optQ.exec()) {
            while (optQ.next()) {
                QVariantMap option;
                option.insert(QStringLiteral("value"), optQ.value(0));
                option.insert(QStringLiteral("label"), optQ.value(1));
                option.insert(QStringLiteral("isDefault"), optQ.value(2).toBool());
                options.push_back(option);
                optionLabels.push_back(optQ.value(1).toString());
            }
        }

        const auto uiType = uiTypeForParam(dataType, uiComponent, options.size());
        QVariantMap row;
        row.insert(QStringLiteral("code"), paramCode);
        row.insert(QStringLiteral("name"), formatParamName(q.value(2).toString(), suffix));
        row.insert(QStringLiteral("range"), rangeText);
        row.insert(QStringLiteral("description"), descText);
        if (!validateMessage.trimmed().isEmpty())
            row.insert(QStringLiteral("validateMessage"), validateMessage.trimmed());
        if (!validateRegex.trimmed().isEmpty())
            row.insert(QStringLiteral("validateRegex"), validateRegex.trimmed());
        if (!q.value(11).isNull())
            row.insert(QStringLiteral("methodMin"), q.value(11));
        if (!q.value(12).isNull())
            row.insert(QStringLiteral("methodMax"), q.value(12));
        row.insert(QStringLiteral("dataType"), dataType);
        row.insert(QStringLiteral("isRequired"), isRequired);
        row.insert(QStringLiteral("type"), uiType);
        row.insert(QStringLiteral("defaultValue"),
                   parseDefaultValue(uiType, dataType, defaultText, options));
        if (uiType == QStringLiteral("select")) {
            row.insert(QStringLiteral("options"), optionLabels);
            row.insert(QStringLiteral("optionEntries"), options);
        }
        out.push_back(row);
    }
    return out;
}

namespace {

bool isEmptyParamValue(const QVariant &value)
{
    if (!value.isValid() || value.isNull())
        return true;
    if (value.metaType().id() == QMetaType::QString)
        return value.toString().trimmed().isEmpty();
    return false;
}

} // namespace

QVariant MethodLibraryDatabase::normalizeValueForRule(const QVariant &raw, const QString &uiType)
{
    if (uiType == QStringLiteral("checkbox"))
        return raw.toBool() || raw.toInt() == 1 ? 1 : 0;
    if (uiType == QStringLiteral("number"))
        return raw;
    return raw.toString();
}

QString MethodLibraryDatabase::valueToStorageText(const QVariant &value)
{
    if (value.metaType().id() == QMetaType::Bool)
        return value.toBool() ? QStringLiteral("1") : QStringLiteral("0");
    return value.toString();
}

QVariantList MethodLibraryDatabase::validateByParameterConstraints(const QString &methodCode,
                                                                   const QVariantMap &valuesByCode) const
{
    QVariantList errors;
    if (!isOpen() || methodCode.trimmed().isEmpty())
        return errors;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT param_code, param_name_cn, suffix_text, data_type, method_min, method_max, "
        "validate_regex, validate_message, is_required, ui_component "
        "FROM v_method_param_detail "
        "WHERE method_code = :code AND is_visible = 1 "
        "ORDER BY display_order ASC, method_param_id ASC"));
    q.bindValue(QStringLiteral(":code"), methodCode.trimmed().toUpper());
    if (!q.exec())
        return errors;

    while (q.next()) {
        const auto code = q.value(0).toString();
        const auto name = formatParamName(q.value(1).toString(), q.value(2).toString());
        const auto dataType = q.value(3).toString().trimmed().toLower();
        const auto uiComponent = q.value(9).toString();
        const auto uiType = uiTypeForParam(dataType, uiComponent, 0);
        const auto raw = valuesByCode.value(code);

        if (q.value(8).toInt() == 1 && isEmptyParamValue(raw)) {
            errors.push_back(QVariantMap{
                {QStringLiteral("paramCode"), code},
                {QStringLiteral("paramName"), name},
                {QStringLiteral("message"), QStringLiteral("请填写有效值")},
            });
            continue;
        }
        if (isEmptyParamValue(raw))
            continue;

        if (dataType == QStringLiteral("decimal") || dataType == QStringLiteral("int")
            || uiType == QStringLiteral("number")) {
            bool ok = false;
            const double value = raw.toDouble(&ok);
            if (!ok) {
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("paramName"), name},
                    {QStringLiteral("message"), QStringLiteral("数值格式无效")},
                });
                continue;
            }
            if (!q.value(4).isNull() && value < q.value(4).toDouble()) {
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("paramName"), name},
                    {QStringLiteral("message"),
                     QStringLiteral("不能小于 %1").arg(q.value(4).toDouble())},
                });
            }
            if (!q.value(5).isNull() && value > q.value(5).toDouble()) {
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("paramName"), name},
                    {QStringLiteral("message"),
                     QStringLiteral("不能大于 %1").arg(q.value(5).toDouble())},
                });
            }
        }

        const auto regex = q.value(6).toString();
        if (!regex.trimmed().isEmpty()) {
            const QRegularExpression re(regex);
            if (re.isValid() && !re.match(raw.toString()).hasMatch()) {
                const auto msg = q.value(7).toString();
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("paramName"), name},
                    {QStringLiteral("message"),
                     msg.isEmpty() ? QStringLiteral("格式不符合要求") : msg},
                });
            }
        }
    }
    return errors;
}

QStringList MethodLibraryDatabase::paramCodesForRule(const qint64 ruleId) const
{
    QStringList codes;
    if (!isOpen() || ruleId <= 0)
        return codes;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT param_code FROM ec_method_rule_param "
        "WHERE rule_id = :rule_id AND is_deleted = 0 "
        "ORDER BY CASE param_role WHEN 'input' THEN 0 WHEN 'condition' THEN 1 ELSE 2 END, id ASC"));
    q.bindValue(QStringLiteral(":rule_id"), ruleId);
    if (!q.exec())
        return codes;

    while (q.next())
        codes.append(q.value(0).toString());
    return codes;
}

QVariantList MethodLibraryDatabase::validateBySubmitRules(const QString &methodCode,
                                                            const QVariantMap &valuesByCode) const
{
    QVariantList errors;
    if (!isOpen() || methodCode.trimmed().isEmpty())
        return errors;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT r.id, r.rule_code, r.expression_type, r.expression_content, r.error_message "
        "FROM v_ec_method_rule r "
        "JOIN v_ec_method m ON r.method_id = m.id "
        "WHERE m.method_code = :code AND r.rule_type = 'validate' "
        "AND r.trigger_phase = 'on_submit' AND r.status = 1 "
        "ORDER BY r.sort_no ASC, r.id ASC"));
    q.bindValue(QStringLiteral(":code"), methodCode.trimmed().toUpper());
    if (!q.exec())
        return errors;

    QVariantMap logicVars;
    QSqlQuery pq(QSqlDatabase::database(m_connectionName));
    pq.prepare(QStringLiteral(
        "SELECT param_code, ui_component, data_type "
        "FROM v_method_param_detail WHERE method_code = :code AND is_visible = 1"));
    pq.bindValue(QStringLiteral(":code"), methodCode.trimmed().toUpper());
    if (pq.exec()) {
        while (pq.next()) {
            const auto code = pq.value(0).toString();
            const auto uiType = uiTypeForParam(pq.value(2).toString(), pq.value(1).toString(), 0);
            logicVars.insert(code, normalizeValueForRule(valuesByCode.value(code), uiType));
        }
    }

    MethodJsonLogic evaluator(logicVars);
    while (q.next()) {
        const auto ruleId = q.value(0).toLongLong();
        const auto ruleCode = q.value(1).toString();
        const auto exprType = q.value(2).toString().trimmed().toLower();
        const auto expr = q.value(3).toString();
        auto errMsg = q.value(4).toString();

        if (exprType != QStringLiteral("jsonlogic"))
            continue;

        QJsonParseError parseError;
        const auto doc = QJsonDocument::fromJson(expr.toUtf8(), &parseError);
        if (parseError.error != QJsonParseError::NoError || !doc.isObject())
            continue;

        if (evaluator.evaluateBoolean(QJsonValue(doc.object())))
            continue;

        const auto relatedCodes = paramCodesForRule(ruleId);
        QString paramCode;
        QString paramName;
        if (!relatedCodes.isEmpty()) {
            paramCode = relatedCodes.first();
            QSqlQuery nameQ(QSqlDatabase::database(m_connectionName));
            nameQ.prepare(QStringLiteral(
                "SELECT param_name_cn, suffix_text FROM v_method_param_detail "
                "WHERE method_code = :code AND param_code = :param LIMIT 1"));
            nameQ.bindValue(QStringLiteral(":code"), methodCode.trimmed().toUpper());
            nameQ.bindValue(QStringLiteral(":param"), paramCode);
            if (nameQ.exec() && nameQ.next())
                paramName = formatParamName(nameQ.value(0).toString(), nameQ.value(1).toString());
        }

        if (errMsg.trimmed().isEmpty())
            errMsg = QStringLiteral("规则校验失败: %1").arg(ruleCode);

        errors.push_back(QVariantMap{
            {QStringLiteral("paramCode"), paramCode},
            {QStringLiteral("paramName"), paramName},
            {QStringLiteral("ruleCode"), ruleCode},
            {QStringLiteral("message"), errMsg},
        });
    }
    return errors;
}

QVariantMap MethodLibraryDatabase::validateMethodParameters(const QString &methodCode,
                                                              const QVariantMap &valuesByCode) const
{
    QVariantList errors = validateByParameterConstraints(methodCode, valuesByCode);
    const auto ruleErrors = validateBySubmitRules(methodCode, valuesByCode);
    for (const auto &entry : ruleErrors)
        errors.push_back(entry);

    QVariantMap result;
    result.insert(QStringLiteral("ok"), errors.isEmpty());
    result.insert(QStringLiteral("errors"), errors);
    return result;
}

QVariantMap MethodLibraryDatabase::loadUserMethodParamValues(const QString &methodUid,
                                                             const QString &ownerUserId) const
{
    QVariantMap out;
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return out;

    QSqlQuery q(QSqlDatabase::database(m_connectionName));
    q.prepare(QStringLiteral(
        "SELECT pv.param_code, pv.param_value_text "
        "FROM ec_user_method_param_value pv "
        "JOIN ec_user_method u ON pv.user_method_id = u.id "
        "WHERE u.method_uid = :uid AND u.owner_user_id = :owner "
        "AND u.is_deleted = 0 AND pv.is_deleted = 0"));
    q.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    q.bindValue(QStringLiteral(":owner"), ownerUserId);
    if (!q.exec())
        return out;

    while (q.next())
        out.insert(q.value(0).toString(), q.value(1));
    return out;
}

bool MethodLibraryDatabase::saveUserMethodParamValues(const QString &methodUid,
                                                      const QVariantMap &valuesByCode,
                                                      const QString &ownerUserId)
{
    if (!isOpen() || methodUid.trimmed().isEmpty())
        return false;

    QSqlQuery idQ(QSqlDatabase::database(m_connectionName));
    idQ.prepare(QStringLiteral(
        "SELECT id FROM ec_user_method "
        "WHERE method_uid = :uid AND owner_user_id = :owner AND is_deleted = 0 LIMIT 1"));
    idQ.bindValue(QStringLiteral(":uid"), methodUid.trimmed());
    idQ.bindValue(QStringLiteral(":owner"), ownerUserId);
    if (!idQ.exec() || !idQ.next())
        return false;

    const qint64 userMethodId = idQ.value(0).toLongLong();
    QSqlQuery upsert(QSqlDatabase::database(m_connectionName));
    upsert.prepare(QStringLiteral(
        "INSERT INTO ec_user_method_param_value (user_method_id, param_code, param_value_text, creator, modifier) "
        "VALUES (:user_method_id, :param_code, :value, 'user', 'user') "
        "ON CONFLICT(user_method_id, param_code) DO UPDATE SET "
        "param_value_text = excluded.param_value_text, modifier = 'user', is_deleted = 0"));

    for (auto it = valuesByCode.cbegin(); it != valuesByCode.cend(); ++it) {
        upsert.bindValue(QStringLiteral(":user_method_id"), userMethodId);
        upsert.bindValue(QStringLiteral(":param_code"), it.key());
        upsert.bindValue(QStringLiteral(":value"), valueToStorageText(it.value()));
        if (!upsert.exec()) {
            m_lastError = upsert.lastError().text();
            return false;
        }
    }
    return true;
}

} // namespace Ms
