#include "db/MethodManagementDatabase.h"

#include "db/DatabaseBackendFactory.h"
#include "db/backends/IDatabaseBackend.h"

#include <QtCore/QUuid>
#include <QtCore/QStringList>
#include <QtCore/QRegularExpression>
#include <QtCore/QSet>
#include <QtSql/QSqlError>
#include <QtSql/QSqlQuery>

namespace Ms {

MethodManagementDatabase::MethodManagementDatabase()
    : m_backend(DatabaseBackendFactory::create(DatabaseKind::Sqlite))
{
}

MethodManagementDatabase::~MethodManagementDatabase()
{
    close();
}

bool MethodManagementDatabase::open(const QString &dbPath)
{
    m_lastError.clear();
    if (!m_backend) {
        m_lastError = QStringLiteral("Database backend is null");
        return false;
    }

    DatabaseConnectionConfig cfg;
    cfg.kind = DatabaseKind::Sqlite;
    cfg.sqliteFilePath = dbPath;
    cfg.connectionName = QStringLiteral("method_management_%1")
                             .arg(QUuid::createUuid().toString(QUuid::Id128));

    if (!m_backend->open(cfg)) {
        m_lastError = m_backend->lastErrorText();
        return false;
    }
    return true;
}

bool MethodManagementDatabase::initSchema()
{
    const QStringList statements = {
        QStringLiteral("PRAGMA foreign_keys = OFF;"),

        QStringLiteral("DROP TABLE IF EXISTS ec_method;"),
        QStringLiteral(
            "CREATE TABLE ec_method ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "method_code TEXT NOT NULL UNIQUE,"
            "method_name_cn TEXT NOT NULL,"
            "method_name_en TEXT,"
            "category_code TEXT,"
            "icon TEXT,"
            "description TEXT,"
            "sort_no INTEGER NOT NULL DEFAULT 0,"
            "status INTEGER NOT NULL DEFAULT 1,"
            "version_no INTEGER NOT NULL DEFAULT 1,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1))"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_method_category_code ON ec_method(category_code);"),
        QStringLiteral("CREATE INDEX idx_ec_method_status ON ec_method(status);"),
        QStringLiteral("CREATE INDEX idx_ec_method_sort_no ON ec_method(sort_no);"),
        QStringLiteral("CREATE INDEX idx_ec_method_is_deleted ON ec_method(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS ec_param_def;"),
        QStringLiteral(
            "CREATE TABLE ec_param_def ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "param_code TEXT NOT NULL UNIQUE,"
            "param_name_cn TEXT NOT NULL,"
            "param_name_en TEXT,"
            "data_type TEXT NOT NULL,"
            "unit TEXT,"
            "precision_scale INTEGER,"
            "default_component TEXT,"
            "value_domain_type TEXT,"
            "standard_min REAL,"
            "standard_max REAL,"
            "standard_step REAL,"
            "placeholder_text TEXT,"
            "help_text TEXT,"
            "remark TEXT,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1))"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_param_def_data_type ON ec_param_def(data_type);"),
        QStringLiteral("CREATE INDEX idx_ec_param_def_value_domain_type ON ec_param_def(value_domain_type);"),
        QStringLiteral("CREATE INDEX idx_ec_param_def_is_deleted ON ec_param_def(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS ec_method_param;"),
        QStringLiteral(
            "CREATE TABLE ec_method_param ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "method_id INTEGER NOT NULL,"
            "param_def_id INTEGER NOT NULL,"
            "group_code TEXT,"
            "group_name TEXT,"
            "tab_code TEXT,"
            "tab_name TEXT,"
            "display_order INTEGER NOT NULL DEFAULT 0,"
            "is_required INTEGER NOT NULL DEFAULT 0 CHECK (is_required IN (0, 1)),"
            "is_visible INTEGER NOT NULL DEFAULT 1 CHECK (is_visible IN (0, 1)),"
            "is_editable INTEGER NOT NULL DEFAULT 1 CHECK (is_editable IN (0, 1)),"
            "is_advanced INTEGER NOT NULL DEFAULT 0 CHECK (is_advanced IN (0, 1)),"
            "is_common INTEGER NOT NULL DEFAULT 0 CHECK (is_common IN (0, 1)),"
            "method_min REAL,"
            "method_max REAL,"
            "method_step REAL,"
            "default_value_text TEXT,"
            "ui_component TEXT,"
            "ui_width TEXT,"
            "suffix_text TEXT,"
            "prefix_text TEXT,"
            "validate_regex TEXT,"
            "validate_message TEXT,"
            "visible_condition TEXT,"
            "enable_condition TEXT,"
            "doc_range_raw TEXT,"
            "doc_desc_raw TEXT,"
            "remark TEXT,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (method_id) REFERENCES ec_method(id),"
            "FOREIGN KEY (param_def_id) REFERENCES ec_param_def(id),"
            "UNIQUE (method_id, param_def_id)"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_method_param_method_id ON ec_method_param(method_id);"),
        QStringLiteral("CREATE INDEX idx_ec_method_param_param_def_id ON ec_method_param(param_def_id);"),
        QStringLiteral("CREATE INDEX idx_ec_method_param_group_code ON ec_method_param(group_code);"),
        QStringLiteral("CREATE INDEX idx_ec_method_param_tab_code ON ec_method_param(tab_code);"),
        QStringLiteral("CREATE INDEX idx_ec_method_param_display_order ON ec_method_param(display_order);"),
        QStringLiteral("CREATE INDEX idx_ec_method_param_is_deleted ON ec_method_param(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS ec_param_option;"),
        QStringLiteral(
            "CREATE TABLE ec_param_option ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "method_param_id INTEGER NOT NULL,"
            "option_value TEXT NOT NULL,"
            "option_label TEXT NOT NULL,"
            "option_order INTEGER NOT NULL DEFAULT 0,"
            "is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),"
            "is_enabled INTEGER NOT NULL DEFAULT 1 CHECK (is_enabled IN (0, 1)),"
            "ext_json TEXT,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (method_param_id) REFERENCES ec_method_param(id)"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_param_option_method_param_id ON ec_param_option(method_param_id);"),
        QStringLiteral("CREATE INDEX idx_ec_param_option_option_order ON ec_param_option(option_order);"),
        QStringLiteral("CREATE INDEX idx_ec_param_option_is_default ON ec_param_option(is_default);"),
        QStringLiteral("CREATE INDEX idx_ec_param_option_is_enabled ON ec_param_option(is_enabled);"),
        QStringLiteral("CREATE INDEX idx_ec_param_option_is_deleted ON ec_param_option(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS ec_method_rule;"),
        QStringLiteral(
            "CREATE TABLE ec_method_rule ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "method_id INTEGER NOT NULL,"
            "rule_code TEXT NOT NULL,"
            "rule_name TEXT NOT NULL,"
            "rule_type TEXT NOT NULL,"
            "trigger_phase TEXT NOT NULL,"
            "expression_type TEXT NOT NULL,"
            "expression_content TEXT NOT NULL,"
            "error_message TEXT,"
            "warn_message TEXT,"
            "action_type TEXT,"
            "action_content TEXT,"
            "sort_no INTEGER NOT NULL DEFAULT 0,"
            "status INTEGER NOT NULL DEFAULT 1,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (method_id) REFERENCES ec_method(id),"
            "UNIQUE (method_id, rule_code)"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_method_rule_method_id ON ec_method_rule(method_id);"),
        QStringLiteral("CREATE INDEX idx_ec_method_rule_rule_type ON ec_method_rule(rule_type);"),
        QStringLiteral("CREATE INDEX idx_ec_method_rule_trigger_phase ON ec_method_rule(trigger_phase);"),
        QStringLiteral("CREATE INDEX idx_ec_method_rule_status ON ec_method_rule(status);"),
        QStringLiteral("CREATE INDEX idx_ec_method_rule_sort_no ON ec_method_rule(sort_no);"),
        QStringLiteral("CREATE INDEX idx_ec_method_rule_is_deleted ON ec_method_rule(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS ec_method_note;"),
        QStringLiteral(
            "CREATE TABLE ec_method_note ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "method_id INTEGER NOT NULL,"
            "note_type TEXT NOT NULL,"
            "note_content TEXT NOT NULL,"
            "display_order INTEGER NOT NULL DEFAULT 0,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (method_id) REFERENCES ec_method(id)"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_method_note_method_id ON ec_method_note(method_id);"),
        QStringLiteral("CREATE INDEX idx_ec_method_note_note_type ON ec_method_note(note_type);"),
        QStringLiteral("CREATE INDEX idx_ec_method_note_display_order ON ec_method_note(display_order);"),
        QStringLiteral("CREATE INDEX idx_ec_method_note_is_deleted ON ec_method_note(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS ec_method_preset;"),
        QStringLiteral(
            "CREATE TABLE ec_method_preset ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "method_id INTEGER NOT NULL,"
            "preset_code TEXT NOT NULL,"
            "preset_name TEXT NOT NULL,"
            "scene_code TEXT,"
            "is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),"
            "status INTEGER NOT NULL DEFAULT 1,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (method_id) REFERENCES ec_method(id),"
            "UNIQUE (method_id, preset_code)"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_method_id ON ec_method_preset(method_id);"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_scene_code ON ec_method_preset(scene_code);"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_is_default ON ec_method_preset(is_default);"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_status ON ec_method_preset(status);"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_is_deleted ON ec_method_preset(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS ec_method_preset_value;"),
        QStringLiteral(
            "CREATE TABLE ec_method_preset_value ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "preset_id INTEGER NOT NULL,"
            "method_param_id INTEGER NOT NULL,"
            "param_value_text TEXT,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (preset_id) REFERENCES ec_method_preset(id),"
            "FOREIGN KEY (method_param_id) REFERENCES ec_method_param(id),"
            "UNIQUE (preset_id, method_param_id)"
            ");"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_value_preset_id ON ec_method_preset_value(preset_id);"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_value_method_param_id ON ec_method_preset_value(method_param_id);"),
        QStringLiteral("CREATE INDEX idx_ec_method_preset_value_is_deleted ON ec_method_preset_value(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS exp_task;"),
        QStringLiteral(
            "CREATE TABLE exp_task ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "task_code TEXT NOT NULL UNIQUE,"
            "task_name TEXT NOT NULL,"
            "method_id INTEGER NOT NULL,"
            "preset_id INTEGER,"
            "task_status TEXT NOT NULL DEFAULT 'draft',"
            "operator_name TEXT,"
            "remark TEXT,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (method_id) REFERENCES ec_method(id),"
            "FOREIGN KEY (preset_id) REFERENCES ec_method_preset(id)"
            ");"),
        QStringLiteral("CREATE INDEX idx_exp_task_method_id ON exp_task(method_id);"),
        QStringLiteral("CREATE INDEX idx_exp_task_preset_id ON exp_task(preset_id);"),
        QStringLiteral("CREATE INDEX idx_exp_task_task_status ON exp_task(task_status);"),
        QStringLiteral("CREATE INDEX idx_exp_task_is_deleted ON exp_task(is_deleted);"),

        QStringLiteral("DROP TABLE IF EXISTS exp_task_param_value;"),
        QStringLiteral(
            "CREATE TABLE exp_task_param_value ("
            "id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "task_id INTEGER NOT NULL,"
            "method_param_id INTEGER NOT NULL,"
            "param_value_text TEXT,"
            "gmt_created TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "gmt_modified TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),"
            "creator TEXT NOT NULL DEFAULT '',"
            "modifier TEXT NOT NULL DEFAULT '',"
            "is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),"
            "FOREIGN KEY (task_id) REFERENCES exp_task(id),"
            "FOREIGN KEY (method_param_id) REFERENCES ec_method_param(id),"
            "UNIQUE (task_id, method_param_id)"
            ");"),
        QStringLiteral("CREATE INDEX idx_exp_task_param_value_task_id ON exp_task_param_value(task_id);"),
        QStringLiteral("CREATE INDEX idx_exp_task_param_value_method_param_id ON exp_task_param_value(method_param_id);"),
        QStringLiteral("CREATE INDEX idx_exp_task_param_value_is_deleted ON exp_task_param_value(is_deleted);"),

        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_method_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_method_gmt_modified AFTER UPDATE ON ec_method FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_method SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_param_def_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_param_def_gmt_modified AFTER UPDATE ON ec_param_def FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_param_def SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_method_param_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_method_param_gmt_modified AFTER UPDATE ON ec_method_param FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_method_param SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_param_option_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_param_option_gmt_modified AFTER UPDATE ON ec_param_option FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_param_option SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_method_rule_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_method_rule_gmt_modified AFTER UPDATE ON ec_method_rule FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_method_rule SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_method_note_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_method_note_gmt_modified AFTER UPDATE ON ec_method_note FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_method_note SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_method_preset_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_method_preset_gmt_modified AFTER UPDATE ON ec_method_preset FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_method_preset SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_ec_method_preset_value_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_ec_method_preset_value_gmt_modified AFTER UPDATE ON ec_method_preset_value FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE ec_method_preset_value SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_exp_task_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_exp_task_gmt_modified AFTER UPDATE ON exp_task FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE exp_task SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),
        QStringLiteral("DROP TRIGGER IF EXISTS trg_exp_task_param_value_gmt_modified;"),
        QStringLiteral("CREATE TRIGGER trg_exp_task_param_value_gmt_modified AFTER UPDATE ON exp_task_param_value FOR EACH ROW WHEN NEW.gmt_modified = OLD.gmt_modified BEGIN UPDATE exp_task_param_value SET gmt_modified = datetime('now', 'localtime') WHERE id = NEW.id; END;"),

        QStringLiteral("DROP VIEW IF EXISTS v_ec_method;"),
        QStringLiteral("CREATE VIEW v_ec_method AS SELECT * FROM ec_method WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_ec_param_def;"),
        QStringLiteral("CREATE VIEW v_ec_param_def AS SELECT * FROM ec_param_def WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_ec_method_param;"),
        QStringLiteral("CREATE VIEW v_ec_method_param AS SELECT * FROM ec_method_param WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_ec_param_option;"),
        QStringLiteral("CREATE VIEW v_ec_param_option AS SELECT * FROM ec_param_option WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_ec_method_rule;"),
        QStringLiteral("CREATE VIEW v_ec_method_rule AS SELECT * FROM ec_method_rule WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_ec_method_note;"),
        QStringLiteral("CREATE VIEW v_ec_method_note AS SELECT * FROM ec_method_note WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_ec_method_preset;"),
        QStringLiteral("CREATE VIEW v_ec_method_preset AS SELECT * FROM ec_method_preset WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_ec_method_preset_value;"),
        QStringLiteral("CREATE VIEW v_ec_method_preset_value AS SELECT * FROM ec_method_preset_value WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_exp_task;"),
        QStringLiteral("CREATE VIEW v_exp_task AS SELECT * FROM exp_task WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_exp_task_param_value;"),
        QStringLiteral("CREATE VIEW v_exp_task_param_value AS SELECT * FROM exp_task_param_value WHERE is_deleted = 0;"),
        QStringLiteral("DROP VIEW IF EXISTS v_method_param_detail;"),
        QStringLiteral(
            "CREATE VIEW v_method_param_detail AS "
            "SELECT "
            "mp.id AS method_param_id, mp.method_id, m.method_code, m.method_name_cn, m.method_name_en, "
            "mp.param_def_id, pd.param_code, pd.param_name_cn, pd.param_name_en, pd.data_type, pd.unit, "
            "pd.precision_scale, pd.default_component, pd.value_domain_type, pd.standard_min, pd.standard_max, "
            "pd.standard_step, pd.placeholder_text, pd.help_text, mp.group_code, mp.group_name, mp.tab_code, "
            "mp.tab_name, mp.display_order, mp.is_required, mp.is_visible, mp.is_editable, mp.is_advanced, "
            "mp.is_common, mp.method_min, mp.method_max, mp.method_step, mp.default_value_text, mp.ui_component, "
            "mp.ui_width, mp.suffix_text, mp.prefix_text, mp.validate_regex, mp.validate_message, "
            "mp.visible_condition, mp.enable_condition, mp.doc_range_raw, mp.doc_desc_raw, mp.remark, "
            "mp.gmt_created, mp.gmt_modified, mp.creator, mp.modifier "
            "FROM v_ec_method_param mp "
            "JOIN v_ec_method m ON mp.method_id = m.id "
            "JOIN v_ec_param_def pd ON mp.param_def_id = pd.id;"),
        QStringLiteral("PRAGMA foreign_keys = ON;")
    };

    for (const auto &sql : statements) {
        if (!execSql(sql))
            return false;
    }
    return seedDemoData();
}

QVariantList MethodManagementDatabase::loadMethodList() const
{
    QVariantList out;
    if (!m_backend || !m_backend->isOpen())
        return out;

    QSqlQuery q(m_backend->database());
    q.prepare(QStringLiteral(
        "SELECT id, method_code, method_name_cn, method_name_en, category_code, description, sort_no "
        "FROM v_ec_method "
        "WHERE status = 1 "
        "ORDER BY sort_no ASC, id ASC"));
    if (!q.exec())
        return out;

    while (q.next()) {
        QVariantMap m;
        m.insert(QStringLiteral("id"), q.value(0));
        m.insert(QStringLiteral("methodCode"), q.value(1));
        m.insert(QStringLiteral("methodNameCn"), q.value(2));
        m.insert(QStringLiteral("methodNameEn"), q.value(3));
        m.insert(QStringLiteral("categoryCode"), q.value(4));
        m.insert(QStringLiteral("description"), q.value(5));
        m.insert(QStringLiteral("sortNo"), q.value(6));
        out.push_back(m);
    }
    return out;
}

QVariantList MethodManagementDatabase::loadMethodParams(int methodId) const
{
    QVariantList out;
    if (!m_backend || !m_backend->isOpen() || methodId <= 0)
        return out;

    QSqlQuery q(m_backend->database());
    q.prepare(QStringLiteral(
        "SELECT method_param_id, param_code, param_name_cn, data_type, unit, precision_scale, "
        "value_domain_type, standard_min, standard_max, standard_step, "
        "method_min, method_max, method_step, default_value_text, "
        "is_required, is_visible, is_editable, ui_component, ui_width, "
        "validate_regex, validate_message, group_name, tab_name "
        "FROM v_method_param_detail "
        "WHERE method_id = :method_id "
        "ORDER BY display_order ASC, method_param_id ASC"));
    q.bindValue(QStringLiteral(":method_id"), methodId);
    if (!q.exec())
        return out;

    QSqlQuery optQ(m_backend->database());
    optQ.prepare(QStringLiteral(
        "SELECT option_value, option_label, is_default "
        "FROM v_ec_param_option "
        "WHERE method_param_id = :method_param_id AND is_enabled = 1 "
        "ORDER BY option_order ASC, id ASC"));

    while (q.next()) {
        QVariantMap m;
        m.insert(QStringLiteral("methodParamId"), q.value(0));
        m.insert(QStringLiteral("paramCode"), q.value(1));
        m.insert(QStringLiteral("paramName"), q.value(2));
        m.insert(QStringLiteral("dataType"), q.value(3));
        m.insert(QStringLiteral("unit"), q.value(4));
        m.insert(QStringLiteral("precisionScale"), q.value(5));
        m.insert(QStringLiteral("valueDomainType"), q.value(6));
        m.insert(QStringLiteral("standardMin"), q.value(7));
        m.insert(QStringLiteral("standardMax"), q.value(8));
        m.insert(QStringLiteral("standardStep"), q.value(9));
        m.insert(QStringLiteral("methodMin"), q.value(10));
        m.insert(QStringLiteral("methodMax"), q.value(11));
        m.insert(QStringLiteral("methodStep"), q.value(12));
        m.insert(QStringLiteral("defaultValue"), q.value(13));
        m.insert(QStringLiteral("isRequired"), q.value(14));
        m.insert(QStringLiteral("isVisible"), q.value(15));
        m.insert(QStringLiteral("isEditable"), q.value(16));
        m.insert(QStringLiteral("uiComponent"), q.value(17));
        m.insert(QStringLiteral("uiWidth"), q.value(18));
        m.insert(QStringLiteral("validateRegex"), q.value(19));
        m.insert(QStringLiteral("validateMessage"), q.value(20));
        m.insert(QStringLiteral("groupName"), q.value(21));
        m.insert(QStringLiteral("tabName"), q.value(22));

        QVariantList options;
        optQ.bindValue(QStringLiteral(":method_param_id"), q.value(0));
        if (optQ.exec()) {
            while (optQ.next()) {
                QVariantMap o;
                o.insert(QStringLiteral("value"), optQ.value(0));
                o.insert(QStringLiteral("label"), optQ.value(1));
                o.insert(QStringLiteral("isDefault"), optQ.value(2));
                options.push_back(o);
            }
        }
        m.insert(QStringLiteral("options"), options);
        out.push_back(m);
    }
    return out;
}

QVariantMap MethodManagementDatabase::validateMethodConfig(int methodId, const QVariantMap &inputValues) const
{
    QVariantList errors = validateByMethodParam(methodId, inputValues);
    const QVariantList ruleErrors = validateByRules(methodId, inputValues);
    for (const auto &e : ruleErrors)
        errors.push_back(e);

    QVariantMap result;
    result.insert(QStringLiteral("ok"), errors.isEmpty());
    result.insert(QStringLiteral("errors"), errors);
    return result;
}

QVariantMap MethodManagementDatabase::generateMethodParams(int methodId, const QVariantMap &inputValues) const
{
    QVariantMap result;
    result.insert(QStringLiteral("ok"), false);
    result.insert(QStringLiteral("methodCode"), QString());
    result.insert(QStringLiteral("values"), QVariantMap());
    result.insert(QStringLiteral("errors"), QVariantList());
    if (!m_backend || !m_backend->isOpen() || methodId <= 0) {
        result.insert(QStringLiteral("errors"),
                      QVariantList{QVariantMap{{QStringLiteral("message"), QStringLiteral("数据库未初始化或methodId非法")}}});
        return result;
    }

    QSqlQuery mq(m_backend->database());
    mq.prepare(QStringLiteral("SELECT method_code FROM v_ec_method WHERE id=:id"));
    mq.bindValue(QStringLiteral(":id"), methodId);
    if (!mq.exec() || !mq.next()) {
        result.insert(QStringLiteral("errors"),
                      QVariantList{QVariantMap{{QStringLiteral("message"), QStringLiteral("方法不存在")}}});
        return result;
    }
    const QString methodCode = mq.value(0).toString();
    result.insert(QStringLiteral("methodCode"), methodCode);

    const QVariantList params = loadMethodParams(methodId);
    QVariantMap values;
    QVariantList errors;
    for (const QVariant &pv : params) {
        const QVariantMap p = pv.toMap();
        const QString code = p.value(QStringLiteral("paramCode")).toString();
        if (code.isEmpty())
            continue;

        QVariant raw = inputValues.value(code);
        if (isEmptyValue(raw))
            raw = p.value(QStringLiteral("defaultValue"));

        const QString dataType = p.value(QStringLiteral("dataType")).toString().trimmed().toLower();
        if (isEmptyValue(raw)) {
            errors.push_back(QVariantMap{
                {QStringLiteral("paramCode"), code},
                {QStringLiteral("message"), QStringLiteral("%1缺少默认值").arg(code)}
            });
            continue;
        }

        QVariant typed = toTypedValue(dataType, raw);
        if (dataType == QStringLiteral("enum")) {
            QSet<QString> allowed;
            const QVariantList options = p.value(QStringLiteral("options")).toList();
            for (const QVariant &ov : options)
                allowed.insert(ov.toMap().value(QStringLiteral("value")).toString());
            const QString s = typed.toString();
            if (!allowed.isEmpty() && !allowed.contains(s)) {
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("message"), QStringLiteral("%1选项无效: %2").arg(code, s)}
                });
                continue;
            }
            typed = s;
        }
        values.insert(code, typed);
    }

    const QVariantMap validateRes = validateMethodConfig(methodId, values);
    const QVariantList validateErrors = validateRes.value(QStringLiteral("errors")).toList();
    for (const QVariant &e : validateErrors)
        errors.push_back(e);

    result.insert(QStringLiteral("ok"), errors.isEmpty());
    result.insert(QStringLiteral("values"), values);
    result.insert(QStringLiteral("errors"), errors);
    return result;
}

bool MethodManagementDatabase::seedDemoData()
{
    if (!m_backend || !m_backend->isOpen())
        return false;

    QSqlQuery q(m_backend->database());
    if (!q.exec(QStringLiteral("SELECT COUNT(1) FROM ec_method")))
        return false;
    if (!q.next())
        return false;
    if (q.value(0).toInt() > 0)
        return true;

    const QStringList seedSql = {
        QStringLiteral("INSERT INTO ec_method(method_code, method_name_cn, method_name_en, category_code, description, sort_no, creator, modifier) VALUES "
                       "('CV', '循环伏安法', 'Cyclic Voltammetry', 'voltammetry', '电化学循环伏安扫描', 10, 'system', 'system'),"
                       "('LSV', '线性扫描伏安法', 'Linear Sweep Voltammetry', 'voltammetry', '电化学线性扫描', 20, 'system', 'system');"),
        QStringLiteral("INSERT INTO ec_param_def(param_code, param_name_cn, data_type, unit, value_domain_type, standard_min, standard_max, standard_step, default_component, creator, modifier) VALUES "
                       "('init_e', '起始电位', 'decimal', 'V', 'range', -2.0, 2.0, 0.01, 'input', 'system', 'system'),"
                       "('final_e', '终止电位', 'decimal', 'V', 'range', -2.0, 2.0, 0.01, 'input', 'system', 'system'),"
                       "('high_e', '高电位', 'decimal', 'V', 'range', -2.0, 2.0, 0.01, 'input', 'system', 'system'),"
                       "('low_e', '低电位', 'decimal', 'V', 'range', -2.0, 2.0, 0.01, 'input', 'system', 'system'),"
                       "('scan_dir', '扫描方向', 'enum', '', 'enum', 0, 0, 0, 'select', 'system', 'system'),"
                       "('scan_rate', '扫描速率', 'decimal', 'V/s', 'range', 0.001, 10.0, 0.001, 'input', 'system', 'system'),"
                       "('segments', '扫描段数', 'int', '', 'range', 1, 50, 1, 'input', 'system', 'system'),"
                       "('sample_interval', '采样间隔', 'decimal', 'V', 'range', 0.0001, 0.1, 0.0001, 'input', 'system', 'system'),"
                       "('quiet_time', '静置时间', 'int', 's', 'range', 0, 600, 1, 'input', 'system', 'system'),"
                       "('sensitivity', '灵敏度', 'enum', '', 'enum', 0, 0, 0, 'select', 'system', 'system'),"
                       "('auto_sensitivity', '自动灵敏度', 'bool', '', 'enum', 0, 1, 1, 'switch', 'system', 'system'),"
                       "('enable_final_e', '终点电位使能', 'bool', '', 'enum', 0, 1, 1, 'switch', 'system', 'system'),"
                       "('aux_signal', '辅助信号', 'bool', '', 'enum', 0, 1, 1, 'switch', 'system', 'system');"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 10, 1, -1.0, 1.0, '0.0', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='init_e';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 20, 1, -1.0, 1.0, '0.8', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='final_e';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 25, 1, -1.0, 1.0, '0.8', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='high_e';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 26, 1, -1.0, 1.0, '-0.8', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='low_e';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, ui_component, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'scan', '扫描参数', 27, 1, 'select', 'POS', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='scan_dir';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'scan', '扫描参数', 30, 1, 0.001, 1.0, '0.05', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='scan_rate';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'scan', '扫描参数', 40, 1, 1, 20, '2', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='segments';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'scan', '扫描参数', 45, 1, 0.0005, 0.05, '0.001', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='sample_interval';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'scan', '扫描参数', 46, 1, 0, 120, '2', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='quiet_time';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, ui_component, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 50, 1, 'select', 'SENS_100UA_V', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='sensitivity';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, ui_component, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 55, 1, 'switch', 'false', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='auto_sensitivity';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, ui_component, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 56, 1, 'switch', 'false', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='enable_final_e';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, ui_component, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 57, 1, 'switch', 'false', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='CV' AND p.param_code='aux_signal';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 10, 1, -1.5, 1.5, '0.0', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='LSV' AND p.param_code='init_e';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'base', '基础参数', 20, 1, -1.5, 1.5, '1.0', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='LSV' AND p.param_code='final_e';"),
        QStringLiteral("INSERT INTO ec_method_param(method_id, param_def_id, group_code, group_name, display_order, is_required, method_min, method_max, default_value_text, creator, modifier) "
                       "SELECT m.id, p.id, 'scan', '扫描参数', 30, 1, 0.001, 2.0, '0.1', 'system', 'system' FROM ec_method m, ec_param_def p WHERE m.method_code='LSV' AND p.param_code='scan_rate';"),
        QStringLiteral("INSERT INTO ec_param_option(method_param_id, option_value, option_label, option_order, is_default, creator, modifier) "
                       "SELECT mp.id, 'POS', '正向(POS)', 10, 1, 'system', 'system' FROM ec_method_param mp JOIN v_method_param_detail v ON v.method_param_id = mp.id WHERE v.method_code='CV' AND v.param_code='scan_dir';"),
        QStringLiteral("INSERT INTO ec_param_option(method_param_id, option_value, option_label, option_order, is_default, creator, modifier) "
                       "SELECT mp.id, 'NEG', '反向(NEG)', 20, 0, 'system', 'system' FROM ec_method_param mp JOIN v_method_param_detail v ON v.method_param_id = mp.id WHERE v.method_code='CV' AND v.param_code='scan_dir';"),
        QStringLiteral("INSERT INTO ec_param_option(method_param_id, option_value, option_label, option_order, is_default, creator, modifier) "
                       "SELECT mp.id, 'SENS_10UA_V', '10uA/V', 10, 0, 'system', 'system' FROM ec_method_param mp JOIN v_method_param_detail v ON v.method_param_id = mp.id WHERE v.method_code='CV' AND v.param_code='sensitivity';"),
        QStringLiteral("INSERT INTO ec_param_option(method_param_id, option_value, option_label, option_order, is_default, creator, modifier) "
                       "SELECT mp.id, 'SENS_100UA_V', '100uA/V', 20, 1, 'system', 'system' FROM ec_method_param mp JOIN v_method_param_detail v ON v.method_param_id = mp.id WHERE v.method_code='CV' AND v.param_code='sensitivity';"),
        QStringLiteral("INSERT INTO ec_param_option(method_param_id, option_value, option_label, option_order, is_default, creator, modifier) "
                       "SELECT mp.id, 'SENS_1MA_V', '1mA/V', 30, 0, 'system', 'system' FROM ec_method_param mp JOIN v_method_param_detail v ON v.method_param_id = mp.id WHERE v.method_code='CV' AND v.param_code='sensitivity';"),
        QStringLiteral("INSERT INTO ec_method_rule(method_id, rule_code, rule_name, rule_type, trigger_phase, expression_type, expression_content, error_message, sort_no, creator, modifier) "
                       "SELECT m.id, 'cv_final_gt_init', '终止电位应大于起始电位', 'validate', 'on_submit', 'custom', 'final_e > init_e', '终止电位必须大于起始电位', 10, 'system', 'system' "
                       "FROM ec_method m WHERE m.method_code='CV';")
    };

    for (const auto &sql : seedSql) {
        if (!execSql(sql))
            return false;
    }
    return true;
}

QVariant MethodManagementDatabase::toTypedValue(const QString &dataType, const QVariant &raw)
{
    if (!raw.isValid())
        return {};
    const QString t = dataType.trimmed().toLower();
    if (t == QStringLiteral("int"))
        return raw.toInt();
    if (t == QStringLiteral("decimal"))
        return raw.toDouble();
    if (t == QStringLiteral("bool"))
        return raw.toBool();
    return raw.toString();
}

bool MethodManagementDatabase::isEmptyValue(const QVariant &v)
{
    if (!v.isValid() || v.isNull())
        return true;
    if (v.metaType().id() == QMetaType::QString)
        return v.toString().trimmed().isEmpty();
    return false;
}

QVariantList MethodManagementDatabase::validateByMethodParam(int methodId, const QVariantMap &inputValues) const
{
    QVariantList errors;
    const auto params = loadMethodParams(methodId);
    for (const auto &pv : params) {
        const QVariantMap p = pv.toMap();
        const QString code = p.value(QStringLiteral("paramCode")).toString();
        if (code.isEmpty())
            continue;

        const QVariant raw = inputValues.value(code);
        const QString name = p.value(QStringLiteral("paramName")).toString();
        const bool required = p.value(QStringLiteral("isRequired")).toInt() == 1;
        if (required && isEmptyValue(raw)) {
            errors.push_back(QVariantMap{
                {QStringLiteral("paramCode"), code},
                {QStringLiteral("message"), QStringLiteral("%1为必填项").arg(name)}
            });
            continue;
        }
        if (isEmptyValue(raw))
            continue;

        const QString dataType = p.value(QStringLiteral("dataType")).toString();
        const QVariant typed = toTypedValue(dataType, raw);
        if (dataType == QStringLiteral("decimal") || dataType == QStringLiteral("int")) {
            bool ok = false;
            const double d = typed.toDouble(&ok);
            if (!ok) {
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("message"), QStringLiteral("%1数值格式无效").arg(name)}
                });
                continue;
            }
            const QVariant vMin = p.value(QStringLiteral("methodMin")).isNull() ? p.value(QStringLiteral("standardMin")) : p.value(QStringLiteral("methodMin"));
            const QVariant vMax = p.value(QStringLiteral("methodMax")).isNull() ? p.value(QStringLiteral("standardMax")) : p.value(QStringLiteral("methodMax"));
            if (vMin.isValid() && !vMin.isNull() && d < vMin.toDouble()) {
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("message"), QStringLiteral("%1不能小于%2").arg(name).arg(vMin.toDouble())}
                });
            }
            if (vMax.isValid() && !vMax.isNull() && d > vMax.toDouble()) {
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("message"), QStringLiteral("%1不能大于%2").arg(name).arg(vMax.toDouble())}
                });
            }
        }
        const QString regex = p.value(QStringLiteral("validateRegex")).toString();
        if (!regex.trimmed().isEmpty()) {
            const QRegularExpression re(regex);
            if (re.isValid() && !re.match(raw.toString()).hasMatch()) {
                const QString msg = p.value(QStringLiteral("validateMessage")).toString();
                errors.push_back(QVariantMap{
                    {QStringLiteral("paramCode"), code},
                    {QStringLiteral("message"), msg.isEmpty() ? QStringLiteral("%1格式不符合要求").arg(name) : msg}
                });
            }
        }
    }
    return errors;
}

QVariantList MethodManagementDatabase::validateByRules(int methodId, const QVariantMap &inputValues) const
{
    QVariantList errors;
    if (!m_backend || !m_backend->isOpen() || methodId <= 0)
        return errors;

    QSqlQuery q(m_backend->database());
    q.prepare(QStringLiteral(
        "SELECT rule_code, expression_type, expression_content, error_message "
        "FROM v_ec_method_rule "
        "WHERE method_id = :method_id AND rule_type = 'validate' AND status = 1 "
        "ORDER BY sort_no ASC, id ASC"));
    q.bindValue(QStringLiteral(":method_id"), methodId);
    if (!q.exec())
        return errors;

    const QRegularExpression binaryExpr(R"(^\s*([A-Za-z_]\w*)\s*(>=|<=|==|!=|>|<)\s*([A-Za-z_]\w*|-?\d+(?:\.\d+)?)\s*$)");
    while (q.next()) {
        const QString ruleCode = q.value(0).toString();
        const QString exprType = q.value(1).toString().toLower();
        const QString expr = q.value(2).toString();
        const QString errMsg = q.value(3).toString();
        if (exprType != QStringLiteral("custom"))
            continue;
        const auto m = binaryExpr.match(expr);
        if (!m.hasMatch())
            continue;

        const QString leftKey = m.captured(1);
        const QString op = m.captured(2);
        const QString rightRaw = m.captured(3);
        bool okLeft = false;
        const double left = inputValues.value(leftKey).toDouble(&okLeft);
        bool okRight = false;
        double right = rightRaw.toDouble(&okRight);
        if (!okRight) {
            right = inputValues.value(rightRaw).toDouble(&okRight);
        }
        if (!okLeft || !okRight)
            continue;

        bool passed = false;
        if (op == QStringLiteral(">")) passed = left > right;
        else if (op == QStringLiteral(">=")) passed = left >= right;
        else if (op == QStringLiteral("<")) passed = left < right;
        else if (op == QStringLiteral("<=")) passed = left <= right;
        else if (op == QStringLiteral("==")) passed = qFuzzyCompare(1.0 + left, 1.0 + right);
        else if (op == QStringLiteral("!=")) passed = !qFuzzyCompare(1.0 + left, 1.0 + right);

        if (!passed) {
            errors.push_back(QVariantMap{
                {QStringLiteral("paramCode"), leftKey},
                {QStringLiteral("ruleCode"), ruleCode},
                {QStringLiteral("message"), errMsg.isEmpty() ? QStringLiteral("规则校验失败: %1").arg(ruleCode) : errMsg}
            });
        }
    }
    return errors;
}

void MethodManagementDatabase::close()
{
    if (m_backend)
        m_backend->close();
}

bool MethodManagementDatabase::isOpen() const
{
    return m_backend && m_backend->isOpen();
}

QString MethodManagementDatabase::lastError() const
{
    return m_lastError;
}

bool MethodManagementDatabase::execSql(const QString &sql)
{
    if (!m_backend || !m_backend->isOpen()) {
        m_lastError = QStringLiteral("Database is not open");
        return false;
    }
    QSqlQuery q(m_backend->database());
    if (!q.exec(sql)) {
        m_lastError = q.lastError().text();
        return false;
    }
    return true;
}

} // namespace Ms

