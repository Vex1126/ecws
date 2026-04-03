-- 1. 删除旧表（先删从表，再删主表）
DROP TABLE IF EXISTS ec_device_channel;
DROP TABLE IF EXISTS ec_device_info;

-- 2. 创建设备主表 (ec_device_info)
CREATE TABLE ec_device_info (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    device_name       TEXT NOT NULL,          -- proto.name
    serial_number     TEXT UNIQUE NOT NULL,   -- proto.serial (16位)
    
    -- 版本信息 (来自 VersionResponseMessage)
    version_major     INTEGER NOT NULL,       -- proto.major
    version_minor     INTEGER NOT NULL,       -- proto.minor
    version_sub_minor INTEGER NOT NULL,       -- proto.subMinor
    build_info        TEXT,                   -- proto.build
    full_version      TEXT,                   -- 冗余全版本字符串
    
    -- 硬件静态属性
    hardware_ver      TEXT DEFAULT '1.0',
    channel_count     INTEGER DEFAULT 8,
    last_magic_code   INTEGER,                -- proto.magic
    
    -- 审计与逻辑删除字段
    gmt_created        DATETIME DEFAULT (datetime('now', 'localtime')), -- 创建时间
    gmt_modified      DATETIME DEFAULT (datetime('now', 'localtime')), -- 修改时间
    creator           TEXT,                   -- 创建人标识
    modifier          TEXT,                   -- 最后修改人标识
    is_deleted        INTEGER DEFAULT 0       -- 逻辑删除 (0:正常, 1:已删除)
);

-- 3. 创建通道明细表 (ec_device_channel)
CREATE TABLE ec_device_channel (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    device_id         INTEGER NOT NULL,       -- 外键关联
    channel_index     INTEGER NOT NULL,       -- 通道索引 (0-7)
    channel_label     TEXT,                   -- 通道名称 (CH1...)
    
    -- 通道硬件属性
    channel_model     TEXT,                   
    channel_serial    TEXT,                   
    hw_version        TEXT DEFAULT '1.0',
    fw_version        TEXT DEFAULT '1.0',
    
    -- 状态与审计
    channel_status    INTEGER DEFAULT 0,
    gmt_created        DATETIME DEFAULT (datetime('now', 'localtime')),
    gmt_modified      DATETIME DEFAULT (datetime('now', 'localtime')),
    creator           TEXT,
    modifier          TEXT,
    is_deleted        INTEGER DEFAULT 0,      -- 逻辑删除

    -- 约束
    UNIQUE(device_id, channel_index),
    FOREIGN KEY (device_id) REFERENCES ec_device_info(id) ON DELETE CASCADE
);

-- 4. 创建自动更新修改时间的触发器
DROP TRIGGER IF EXISTS trg_ec_device_gmt_modified;
CREATE TRIGGER trg_ec_device_gmt_modified
AFTER UPDATE ON ec_device
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_device
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;

DROP TRIGGER IF EXISTS trg_ec_device_channel_gmt_modified;
CREATE TRIGGER trg_ec_device_channel_gmt_modified
AFTER UPDATE ON ec_device_channel
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_device_channel
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;

-- =========================================================
-- 1. 方法主表
-- =========================================================
DROP TABLE IF EXISTS ec_method;

CREATE TABLE ec_method (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    method_code       TEXT NOT NULL UNIQUE,         -- 方法编码，如 CV/LSV/DPV/EIS
    method_name_cn    TEXT NOT NULL,                -- 方法中文名
    method_name_en    TEXT,                         -- 方法英文名
    category_code     TEXT,                         -- 方法分类，如 voltammetry / impedance / chrono
    icon              TEXT,                         -- 前端图标
    description       TEXT,                         -- 方法简介
    sort_no           INTEGER NOT NULL DEFAULT 0,   -- 显示顺序
    status            INTEGER NOT NULL DEFAULT 1,   -- 1启用 0停用
    version_no        INTEGER NOT NULL DEFAULT 1,   -- 方法配置版本

    gmt_created       TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified      TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator           TEXT NOT NULL DEFAULT '',
    modifier          TEXT NOT NULL DEFAULT '',
    is_deleted        INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1))
);

CREATE INDEX idx_ec_method_category_code ON ec_method(category_code);
CREATE INDEX idx_ec_method_status ON ec_method(status);
CREATE INDEX idx_ec_method_sort_no ON ec_method(sort_no);
CREATE INDEX idx_ec_method_is_deleted ON ec_method(is_deleted);


-- =========================================================
-- 2. 参数定义字典表
-- =========================================================
DROP TABLE IF EXISTS ec_param_def;

CREATE TABLE ec_param_def (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    param_code          TEXT NOT NULL UNIQUE,       -- 参数编码，如 init_e / final_e / scan_rate
    param_name_cn       TEXT NOT NULL,              -- 参数中文名
    param_name_en       TEXT,                       -- 参数英文名
    data_type           TEXT NOT NULL,              -- decimal/int/string/bool/enum/json
    unit                TEXT,                       -- 单位，如 V、A、Hz、s
    precision_scale     INTEGER,                    -- 小数位数
    default_component   TEXT,                       -- 默认前端控件类型：input/select/switch/checkbox/radio
    value_domain_type   TEXT,                       -- 值域类型：range/enum/free
    standard_min        REAL,                       -- 标准最小值
    standard_max        REAL,                       -- 标准最大值
    standard_step       REAL,                       -- 推荐步长
    placeholder_text    TEXT,                       -- 占位提示
    help_text           TEXT,                       -- 帮助说明
    remark              TEXT,                       -- 备注

    gmt_created         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified        TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator             TEXT NOT NULL DEFAULT '',
    modifier            TEXT NOT NULL DEFAULT '',
    is_deleted          INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1))
);

CREATE INDEX idx_ec_param_def_data_type ON ec_param_def(data_type);
CREATE INDEX idx_ec_param_def_value_domain_type ON ec_param_def(value_domain_type);
CREATE INDEX idx_ec_param_def_is_deleted ON ec_param_def(is_deleted);


-- =========================================================
-- 3. 方法参数配置表
-- =========================================================
DROP TABLE IF EXISTS ec_method_param;

CREATE TABLE ec_method_param (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    method_id            INTEGER NOT NULL,          -- 方法ID
    param_def_id         INTEGER NOT NULL,          -- 参数定义ID

    group_code           TEXT,                      -- 分组编码，如 base/scan/pulse/acquire/protection
    group_name           TEXT,                      -- 分组名称
    tab_code             TEXT,                      -- 页签编码
    tab_name             TEXT,                      -- 页签名称

    display_order        INTEGER NOT NULL DEFAULT 0,
    is_required          INTEGER NOT NULL DEFAULT 0 CHECK (is_required IN (0, 1)),
    is_visible           INTEGER NOT NULL DEFAULT 1 CHECK (is_visible IN (0, 1)),
    is_editable          INTEGER NOT NULL DEFAULT 1 CHECK (is_editable IN (0, 1)),
    is_advanced          INTEGER NOT NULL DEFAULT 0 CHECK (is_advanced IN (0, 1)),
    is_common            INTEGER NOT NULL DEFAULT 0 CHECK (is_common IN (0, 1)),

    method_min           REAL,                      -- 该方法下实际最小值
    method_max           REAL,                      -- 该方法下实际最大值
    method_step          REAL,                      -- 该方法下实际步长
    default_value_text   TEXT,                      -- 默认值，统一文本存储，前端按 data_type 解析
    ui_component         TEXT,                      -- 控件类型，可覆盖字典定义
    ui_width             TEXT,                      -- 宽度，如 half/full
    suffix_text          TEXT,                      -- 后缀
    prefix_text          TEXT,                      -- 前缀

    validate_regex       TEXT,                      -- 正则校验
    validate_message     TEXT,                      -- 校验提示
    visible_condition    TEXT,                      -- 显示条件表达式(JSON/DSL)
    enable_condition     TEXT,                      -- 启用条件表达式(JSON/DSL)

    doc_range_raw        TEXT,                      -- 文档中的原始范围文本
    doc_desc_raw         TEXT,                      -- 文档中的原始说明
    remark               TEXT,                      -- 备注

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (method_id) REFERENCES ec_method(id),
    FOREIGN KEY (param_def_id) REFERENCES ec_param_def(id),
    UNIQUE (method_id, param_def_id)
);

CREATE INDEX idx_ec_method_param_method_id ON ec_method_param(method_id);
CREATE INDEX idx_ec_method_param_param_def_id ON ec_method_param(param_def_id);
CREATE INDEX idx_ec_method_param_group_code ON ec_method_param(group_code);
CREATE INDEX idx_ec_method_param_tab_code ON ec_method_param(tab_code);
CREATE INDEX idx_ec_method_param_display_order ON ec_method_param(display_order);
CREATE INDEX idx_ec_method_param_is_deleted ON ec_method_param(is_deleted);


-- =========================================================
-- 4. 参数枚举选项表
-- =========================================================
DROP TABLE IF EXISTS ec_param_option;

CREATE TABLE ec_param_option (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    method_param_id      INTEGER NOT NULL,          -- 方法参数配置ID
    option_value         TEXT NOT NULL,             -- 实际值
    option_label         TEXT NOT NULL,             -- 显示值
    option_order         INTEGER NOT NULL DEFAULT 0,
    is_default           INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
    is_enabled           INTEGER NOT NULL DEFAULT 1 CHECK (is_enabled IN (0, 1)),
    ext_json             TEXT,                      -- 扩展信息(JSON)

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (method_param_id) REFERENCES ec_method_param(id)
);

CREATE INDEX idx_ec_param_option_method_param_id ON ec_param_option(method_param_id);
CREATE INDEX idx_ec_param_option_option_order ON ec_param_option(option_order);
CREATE INDEX idx_ec_param_option_is_default ON ec_param_option(is_default);
CREATE INDEX idx_ec_param_option_is_enabled ON ec_param_option(is_enabled);
CREATE INDEX idx_ec_param_option_is_deleted ON ec_param_option(is_deleted);


-- =========================================================
-- 5. 方法规则表
-- =========================================================
DROP TABLE IF EXISTS ec_method_rule;

CREATE TABLE ec_method_rule (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    method_id            INTEGER NOT NULL,          -- 方法ID
    rule_code            TEXT NOT NULL,             -- 规则编码
    rule_name            TEXT NOT NULL,             -- 规则名称
    rule_type            TEXT NOT NULL,             -- validate/compute/show_enable/warn
    trigger_phase        TEXT NOT NULL,             -- on_change/on_submit/on_load
    expression_type      TEXT NOT NULL,             -- spel/js/jsonlogic/custom
    expression_content   TEXT NOT NULL,             -- 表达式内容
    error_message        TEXT,                      -- 错误提示
    warn_message         TEXT,                      -- 警告提示
    action_type          TEXT,                      -- block/warn/auto_fill/auto_adjust
    action_content       TEXT,                      -- 动作内容
    sort_no              INTEGER NOT NULL DEFAULT 0,
    status               INTEGER NOT NULL DEFAULT 1,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (method_id) REFERENCES ec_method(id),
    UNIQUE (method_id, rule_code)
);

CREATE INDEX idx_ec_method_rule_method_id ON ec_method_rule(method_id);
CREATE INDEX idx_ec_method_rule_rule_type ON ec_method_rule(rule_type);
CREATE INDEX idx_ec_method_rule_trigger_phase ON ec_method_rule(trigger_phase);
CREATE INDEX idx_ec_method_rule_status ON ec_method_rule(status);
CREATE INDEX idx_ec_method_rule_sort_no ON ec_method_rule(sort_no);
CREATE INDEX idx_ec_method_rule_is_deleted ON ec_method_rule(is_deleted);


-- =========================================================
-- 6. 方法技术说明表
-- =========================================================
DROP TABLE IF EXISTS ec_method_note;

CREATE TABLE ec_method_note (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    method_id            INTEGER NOT NULL,
    note_type            TEXT NOT NULL,             -- note/warning/tip/limitation
    note_content         TEXT NOT NULL,
    display_order        INTEGER NOT NULL DEFAULT 0,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (method_id) REFERENCES ec_method(id)
);

CREATE INDEX idx_ec_method_note_method_id ON ec_method_note(method_id);
CREATE INDEX idx_ec_method_note_note_type ON ec_method_note(note_type);
CREATE INDEX idx_ec_method_note_display_order ON ec_method_note(display_order);
CREATE INDEX idx_ec_method_note_is_deleted ON ec_method_note(is_deleted);


-- =========================================================
-- 7. 方法预设主表
-- =========================================================
DROP TABLE IF EXISTS ec_method_preset;

CREATE TABLE ec_method_preset (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    method_id            INTEGER NOT NULL,
    preset_code          TEXT NOT NULL,
    preset_name          TEXT NOT NULL,
    scene_code           TEXT,                      -- 场景编码
    is_default           INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
    status               INTEGER NOT NULL DEFAULT 1,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (method_id) REFERENCES ec_method(id),
    UNIQUE (method_id, preset_code)
);

CREATE INDEX idx_ec_method_preset_method_id ON ec_method_preset(method_id);
CREATE INDEX idx_ec_method_preset_scene_code ON ec_method_preset(scene_code);
CREATE INDEX idx_ec_method_preset_is_default ON ec_method_preset(is_default);
CREATE INDEX idx_ec_method_preset_status ON ec_method_preset(status);
CREATE INDEX idx_ec_method_preset_is_deleted ON ec_method_preset(is_deleted);


-- =========================================================
-- 8. 方法预设参数值表
-- =========================================================
DROP TABLE IF EXISTS ec_method_preset_value;

CREATE TABLE ec_method_preset_value (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    preset_id            INTEGER NOT NULL,
    method_param_id      INTEGER NOT NULL,
    param_value_text     TEXT,                      -- 统一文本存储，前端按类型解析

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (preset_id) REFERENCES ec_method_preset(id),
    FOREIGN KEY (method_param_id) REFERENCES ec_method_param(id),
    UNIQUE (preset_id, method_param_id)
);

CREATE INDEX idx_ec_method_preset_value_preset_id ON ec_method_preset_value(preset_id);
CREATE INDEX idx_ec_method_preset_value_method_param_id ON ec_method_preset_value(method_param_id);
CREATE INDEX idx_ec_method_preset_value_is_deleted ON ec_method_preset_value(is_deleted);


-- =========================================================
-- 9. 实验任务表（建议补充：方法定义和实际实验分离）
-- =========================================================
DROP TABLE IF EXISTS exp_task;

CREATE TABLE exp_task (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    task_code            TEXT NOT NULL UNIQUE,
    task_name            TEXT NOT NULL,
    method_id            INTEGER NOT NULL,
    preset_id            INTEGER,
    task_status          TEXT NOT NULL DEFAULT 'draft',    -- draft/running/finished/cancelled
    operator_name        TEXT,
    remark               TEXT,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (method_id) REFERENCES ec_method(id),
    FOREIGN KEY (preset_id) REFERENCES ec_method_preset(id)
);

CREATE INDEX idx_exp_task_method_id ON exp_task(method_id);
CREATE INDEX idx_exp_task_preset_id ON exp_task(preset_id);
CREATE INDEX idx_exp_task_task_status ON exp_task(task_status);
CREATE INDEX idx_exp_task_is_deleted ON exp_task(is_deleted);


-- =========================================================
-- 10. 实验任务参数值表
-- =========================================================
DROP TABLE IF EXISTS exp_task_param_value;

CREATE TABLE exp_task_param_value (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    task_id              INTEGER NOT NULL,
    method_param_id      INTEGER NOT NULL,
    param_value_text     TEXT,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (task_id) REFERENCES exp_task(id),
    FOREIGN KEY (method_param_id) REFERENCES ec_method_param(id),
    UNIQUE (task_id, method_param_id)
);

CREATE INDEX idx_exp_task_param_value_task_id ON exp_task_param_value(task_id);
CREATE INDEX idx_exp_task_param_value_method_param_id ON exp_task_param_value(method_param_id);
CREATE INDEX idx_exp_task_param_value_is_deleted ON exp_task_param_value(is_deleted);


-- =========================================================
-- SQLite 自动更新时间 gmt_modified Trigger 全套脚本
-- 说明：
-- 1. 在记录被 UPDATE 后，自动把 gmt_modified 更新为当前本地时间
-- 2. 使用 AFTER UPDATE + WHEN 判断，避免死循环更新
-- 3. 仅在 gmt_modified 未被本次更新手动修改时自动刷新
-- =========================================================


-- =========================================================
-- 1. ec_method
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_gmt_modified;

CREATE TRIGGER trg_ec_method_gmt_modified
AFTER UPDATE ON ec_method
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 2. ec_param_def
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_param_def_gmt_modified;

CREATE TRIGGER trg_ec_param_def_gmt_modified
AFTER UPDATE ON ec_param_def
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_param_def
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 3. ec_method_param
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_param_gmt_modified;

CREATE TRIGGER trg_ec_method_param_gmt_modified
AFTER UPDATE ON ec_method_param
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method_param
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 4. ec_param_option
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_param_option_gmt_modified;

CREATE TRIGGER trg_ec_param_option_gmt_modified
AFTER UPDATE ON ec_param_option
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_param_option
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 5. ec_method_rule
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_rule_gmt_modified;

CREATE TRIGGER trg_ec_method_rule_gmt_modified
AFTER UPDATE ON ec_method_rule
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method_rule
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 6. ec_method_note
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_note_gmt_modified;

CREATE TRIGGER trg_ec_method_note_gmt_modified
AFTER UPDATE ON ec_method_note
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method_note
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 7. ec_method_preset
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_preset_gmt_modified;

CREATE TRIGGER trg_ec_method_preset_gmt_modified
AFTER UPDATE ON ec_method_preset
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method_preset
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 8. ec_method_preset_value
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_preset_value_gmt_modified;

CREATE TRIGGER trg_ec_method_preset_value_gmt_modified
AFTER UPDATE ON ec_method_preset_value
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method_preset_value
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 9. exp_task
-- =========================================================
DROP TRIGGER IF EXISTS trg_exp_task_gmt_modified;

CREATE TRIGGER trg_exp_task_gmt_modified
AFTER UPDATE ON exp_task
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE exp_task
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 10. exp_task_param_value
-- =========================================================
DROP TRIGGER IF EXISTS trg_exp_task_param_value_gmt_modified;

CREATE TRIGGER trg_exp_task_param_value_gmt_modified
AFTER UPDATE ON exp_task_param_value
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE exp_task_param_value
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 逻辑删除视图 SQL
-- 说明：
-- 1. 每张表对应一个 v_ 前缀视图
-- 2. 统一过滤 is_deleted = 0
-- 3. 业务查询优先查视图，不直接查物理表
-- =========================================================


-- =========================================================
-- 1. ec_method
-- =========================================================
DROP VIEW IF EXISTS v_ec_method;

CREATE VIEW v_ec_method AS
SELECT *
FROM ec_method
WHERE is_deleted = 0;


-- =========================================================
-- 2. ec_param_def
-- =========================================================
DROP VIEW IF EXISTS v_ec_param_def;

CREATE VIEW v_ec_param_def AS
SELECT *
FROM ec_param_def
WHERE is_deleted = 0;


-- =========================================================
-- 3. ec_method_param
-- =========================================================
DROP VIEW IF EXISTS v_ec_method_param;

CREATE VIEW v_ec_method_param AS
SELECT *
FROM ec_method_param
WHERE is_deleted = 0;


-- =========================================================
-- 4. ec_param_option
-- =========================================================
DROP VIEW IF EXISTS v_ec_param_option;

CREATE VIEW v_ec_param_option AS
SELECT *
FROM ec_param_option
WHERE is_deleted = 0;


-- =========================================================
-- 5. ec_method_rule
-- =========================================================
DROP VIEW IF EXISTS v_ec_method_rule;

CREATE VIEW v_ec_method_rule AS
SELECT *
FROM ec_method_rule
WHERE is_deleted = 0;


-- =========================================================
-- 6. ec_method_note
-- =========================================================
DROP VIEW IF EXISTS v_ec_method_note;

CREATE VIEW v_ec_method_note AS
SELECT *
FROM ec_method_note
WHERE is_deleted = 0;


-- =========================================================
-- 7. ec_method_preset
-- =========================================================
DROP VIEW IF EXISTS v_ec_method_preset;

CREATE VIEW v_ec_method_preset AS
SELECT *
FROM ec_method_preset
WHERE is_deleted = 0;


-- =========================================================
-- 8. ec_method_preset_value
-- =========================================================
DROP VIEW IF EXISTS v_ec_method_preset_value;

CREATE VIEW v_ec_method_preset_value AS
SELECT *
FROM ec_method_preset_value
WHERE is_deleted = 0;


-- =========================================================
-- 9. exp_task
-- =========================================================
DROP VIEW IF EXISTS v_exp_task;

CREATE VIEW v_exp_task AS
SELECT *
FROM exp_task
WHERE is_deleted = 0;


-- =========================================================
-- 10. exp_task_param_value
-- =========================================================
DROP VIEW IF EXISTS v_exp_task_param_value;

CREATE VIEW v_exp_task_param_value AS
SELECT *
FROM exp_task_param_value
WHERE is_deleted = 0;


-- =========================================================
-- 11. v_method_param_detail 方法、参数字典、方法参数配置拼在一起
-- =========================================================
DROP VIEW IF EXISTS v_method_param_detail;
CREATE VIEW v_method_param_detail AS
SELECT
    mp.id AS method_param_id,
    mp.method_id,
    m.method_code,
    m.method_name_cn,
    m.method_name_en,
    mp.param_def_id,
    pd.param_code,
    pd.param_name_cn,
    pd.param_name_en,
    pd.data_type,
    pd.unit,
    pd.precision_scale,
    pd.default_component,
    pd.value_domain_type,
    pd.standard_min,
    pd.standard_max,
    pd.standard_step,
    pd.placeholder_text,
    pd.help_text,

    mp.group_code,
    mp.group_name,
    mp.tab_code,
    mp.tab_name,
    mp.display_order,
    mp.is_required,
    mp.is_visible,
    mp.is_editable,
    mp.is_advanced,
    mp.is_common,
    mp.method_min,
    mp.method_max,
    mp.method_step,
    mp.default_value_text,
    mp.ui_component,
    mp.ui_width,
    mp.suffix_text,
    mp.prefix_text,
    mp.validate_regex,
    mp.validate_message,
    mp.visible_condition,
    mp.enable_condition,
    mp.doc_range_raw,
    mp.doc_desc_raw,
    mp.remark,

    mp.gmt_created,
    mp.gmt_modified,
    mp.creator,
    mp.modifier
FROM v_ec_method_param mp
JOIN v_ec_method m
  ON mp.method_id = m.id
JOIN v_ec_param_def pd
  ON mp.param_def_id = pd.id;


-- =========================================================
-- 初始化：循环伏安法（CV）
-- =========================================================

-- -----------------------------
-- 1. 方法主表
-- -----------------------------
INSERT INTO ec_method (
    method_code,
    method_name_cn,
    method_name_en,
    category_code,
    icon,
    description,
    sort_no,
    status,
    version_no,
    creator,
    modifier,
    is_deleted
)
VALUES (
    'CV',
    '循环伏安法',
    'Cyclic Voltammetry',
    'voltammetry',
    'icon-cv',
    '循环伏安法（CV）用于在设定电位范围内往返扫描，记录电流-电位关系，用于分析氧化还原行为、电极反应可逆性及电化学特征。',
    10,
    1,
    1,
    'system',
    'system',
    0
);


-- -----------------------------
-- 2. 参数字典表
--    仅插入 CV 当前需要的参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'init_e',
    '初始电位',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入初始电位',
    '起始电压',
    'CV基础参数',
    'system', 'system', 0
),
(
    'high_e',
    '上限电位',
    'High E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入上限电位',
    '电位扫描上限',
    'CV基础参数',
    'system', 'system', 0
),
(
    'low_e',
    '下限电位',
    'Low E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入下限电位',
    '电位扫描下限',
    'CV基础参数',
    'system', 'system', 0
),
(
    'init_pn',
    '初始方向',
    'Init P/N',
    'enum',
    NULL,
    NULL,
    'radio',
    'enum',
    NULL,
    NULL,
    NULL,
    '请选择初始方向',
    '初始扫描方向',
    '正向/反向',
    'system', 'system', 0
),
(
    'scan_rate',
    '扫描速率',
    'Scan Rate',
    'decimal',
    'V/s',
    6,
    'input',
    'range',
    0.000001,
    10000,
    0.000001,
    '请输入扫描速率',
    '电位扫描速率',
    'CV扫描参数',
    'system', 'system', 0
),
(
    'sweep_segments',
    '扫描段数',
    'Sweep Segments',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    1000000,
    1,
    '请输入扫描段数',
    '扫描段数（每段为半周期）',
    'CV扫描参数',
    'system', 'system', 0
),
(
    'sample_int',
    '采样间隔',
    'Sample Int.',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.064,
    0.001,
    '请输入采样间隔',
    '数据采样间隔',
    'CV采样参数',
    'system', 'system', 0
),
(
    'quiet_time',
    '静置时间',
    'Quiet Time',
    'decimal',
    'sec',
    3,
    'input',
    'range',
    0,
    100000,
    0.1,
    '请输入静置时间',
    '电位扫描前静置时间',
    'CV基础参数',
    'system', 'system', 0
),
(
    'sensitivity',
    '灵敏度',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    0.000000000001,
    0.1,
    0.000000000001,
    '请输入灵敏度',
    '灵敏度量程',
    'CV量程参数',
    'system', 'system', 0
),
(
    'auto_sens',
    '自动灵敏度',
    'Auto Sens',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请选择是否启用自动灵敏度',
    '运行中自动切换灵敏度',
    '勾选/取消',
    'system', 'system', 0
),
(
    'enable_final_e',
    '启用终止电位',
    'Enable Final E',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请选择是否启用终止电位',
    '允许扫描终止于最终电位',
    '勾选/取消',
    'system', 'system', 0
),
(
    'aux_signal_rec',
    '辅助信号记录',
    'Aux. Signal Rec.',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请选择是否记录辅助信号',
    '记录外部信号',
    '勾选/取消',
    'system', 'system', 0
);


-- -----------------------------
-- 3. 方法参数配置表
-- -----------------------------
INSERT INTO ec_method_param (
    method_id, param_def_id,
    group_code, group_name,
    tab_code, tab_name,
    display_order,
    is_required, is_visible, is_editable, is_advanced, is_common,
    method_min, method_max, method_step,
    default_value_text,
    ui_component, ui_width, suffix_text, prefix_text,
    validate_regex, validate_message,
    visible_condition, enable_condition,
    doc_range_raw, doc_desc_raw, remark,
    creator, modifier, is_deleted
)
SELECT
    m.id,
    p.id,
    cfg.group_code,
    cfg.group_name,
    cfg.tab_code,
    cfg.tab_name,
    cfg.display_order,
    cfg.is_required,
    cfg.is_visible,
    cfg.is_editable,
    cfg.is_advanced,
    cfg.is_common,
    cfg.method_min,
    cfg.method_max,
    cfg.method_step,
    cfg.default_value_text,
    cfg.ui_component,
    cfg.ui_width,
    cfg.suffix_text,
    cfg.prefix_text,
    cfg.validate_regex,
    cfg.validate_message,
    cfg.visible_condition,
    cfg.enable_condition,
    cfg.doc_range_raw,
    cfg.doc_desc_raw,
    cfg.remark,
    'system',
    'system',
    0
FROM ec_method m
JOIN ec_param_def p
JOIN (
    SELECT 'init_e'          AS param_code, 'base'      AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10  AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10.0 AS method_min, 10.0 AS method_max, 0.001 AS method_step, '0'      AS default_value_text, 'input'  AS ui_component, 'half' AS ui_width, 'V'   AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10'              AS doc_range_raw, '起始电压'                 AS doc_desc_raw, 'CV基础参数' AS remark
    UNION ALL
    SELECT 'high_e',               'base',     '基础参数',               'basic',          '基础设置',         20, 1,1,1,0,1, -10.0,10.0,0.001, '1',      'input',  'half', 'V',   NULL, NULL, NULL, NULL, NULL, '-10~10',              '电位扫描上限',             'CV基础参数'
    UNION ALL
    SELECT 'low_e',                'base',     '基础参数',               'basic',          '基础设置',         30, 1,1,1,0,1, -10.0,10.0,0.001, '-1',     'input',  'half', 'V',   NULL, NULL, NULL, NULL, NULL, '-10~10',              '电位扫描下限',             'CV基础参数'
    UNION ALL
    SELECT 'init_pn',              'base',     '基础参数',               'basic',          '基础设置',         40, 1,1,1,0,1, NULL,NULL,NULL,   'Pos',    'radio',  'half', NULL,  NULL, NULL, NULL, NULL, NULL, '正向/反向',            '初始扫描方向',             '枚举参数'
    UNION ALL
    SELECT 'scan_rate',            'scan',     '扫描参数',               'basic',          '基础设置',         50, 1,1,1,0,1, 0.000001,10000,0.000001,'0.1',   'input',  'half', 'V/s', NULL, NULL, NULL, NULL, NULL, '1e-6 - 10000',        '电位扫描速率',             'CV扫描参数'
    UNION ALL
    SELECT 'sweep_segments',       'scan',     '扫描参数',               'basic',          '基础设置',         60, 1,1,1,0,0, 1,1000000,1,      '2',      'input',  'half', NULL,  NULL, '^[0-9]+$', '请输入正整数', NULL, NULL, '1 - 1000000',         '扫描段数（每段为半周期）', 'CV扫描参数'
    UNION ALL
    SELECT 'sample_int',           'acquire',  '采样参数',               'basic',          '基础设置',         70, 1,1,1,0,1, 0.001,0.064,0.001,'0.001',  'input',  'half', 'V',   NULL, NULL, NULL, NULL, NULL, '0.001 - 0.064',       '数据采样间隔',             'CV采样参数'
    UNION ALL
    SELECT 'quiet_time',           'base',     '基础参数',               'basic',          '基础设置',         80, 0,1,1,0,0, 0,100000,0.1,     '0',      'input',  'half', 'sec', NULL, NULL, NULL, NULL, NULL, '0 - 100000',          '电位扫描前静置时间',       'CV基础参数'
    UNION ALL
    SELECT 'sensitivity',          'sensitivity','量程参数',             'advanced',       '高级设置',         90, 0,1,1,1,0, 0.000000000001,0.1,0.000000000001,'1e-6', 'input','half','A/V',NULL,NULL,NULL,NULL,'{"field":"auto_sens","op":"==","value":"0"}','1e-12 - 0.1','灵敏度量程','自动灵敏度启用时手动灵敏度无效'
    UNION ALL
    SELECT 'auto_sens',            'sensitivity','量程参数',             'advanced',       '高级设置',         100,0,1,1,1,0, NULL,NULL,NULL,   '0',      'switch', 'half', NULL,  NULL, NULL, NULL, NULL, NULL, '勾选/取消',           '运行中自动切换灵敏度',     '布尔参数'
    UNION ALL
    SELECT 'enable_final_e',       'advanced_logic','终止控制',          'advanced',       '高级设置',         110,0,1,1,1,0, NULL,NULL,NULL,   '0',      'switch', 'half', NULL,  NULL, NULL, NULL, NULL, NULL, '勾选/取消',           '允许扫描终止于最终电位',   '布尔参数'
    UNION ALL
    SELECT 'aux_signal_rec',       'advanced_logic','辅助信号',          'advanced',       '高级设置',         120,0,1,1,1,0, NULL,NULL,NULL,   '0',      'switch', 'half', NULL,  NULL, NULL, NULL, NULL, NULL, '勾选/取消',           '记录外部信号',             '布尔参数'
) cfg
WHERE m.method_code = 'CV'
  AND p.param_code = cfg.param_code;


-- -----------------------------
-- 4. 枚举选项表
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id,
    option_value,
    option_label,
    option_order,
    is_default,
    is_enabled,
    ext_json,
    creator,
    modifier,
    is_deleted
)
SELECT mp.id, 'Pos', '正向', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CV' AND pd.param_code = 'init_pn';

INSERT INTO ec_param_option (
    method_param_id,
    option_value,
    option_label,
    option_order,
    is_default,
    is_enabled,
    ext_json,
    creator,
    modifier,
    is_deleted
)
SELECT mp.id, 'Neg', '反向', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CV' AND pd.param_code = 'init_pn';

INSERT INTO ec_param_option (
    method_param_id,
    option_value,
    option_label,
    option_order,
    is_default,
    is_enabled,
    ext_json,
    creator,
    modifier,
    is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CV' AND pd.param_code IN ('auto_sens','enable_final_e','aux_signal_rec');

INSERT INTO ec_param_option (
    method_param_id,
    option_value,
    option_label,
    option_order,
    is_default,
    is_enabled,
    ext_json,
    creator,
    modifier,
    is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CV' AND pd.param_code IN ('auto_sens','enable_final_e','aux_signal_rec');


-- -----------------------------
-- 5. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '电位增量规则：扫描速率≤1000 V/s时为0.1 mV；5000 V/s时为1 mV；10000 V/s时为2 mV。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '上限电位与下限电位差值需≥0.01 V。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'tip', '若输入不合理的上限/下限电位，系统将自动校正。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'tip', '系统会根据初始电位、上限电位、下限电位自动校准初始扫描方向。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '最大电位扫描范围为13.1 V。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '采样间隔自适应规则：扫描速率≤1000 V/s时最大1 mV；≤2000 V/s时最大2 mV；≤5000 V/s时最大5 mV；≤10000 V/s时最大10 mV；高速扫描时系统会自动增大采样间隔。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '大扫描段数时，采样间隔可能自动增至0.02 V；高速扫描时受64K内存点数限制，低速扫描时受系统最大数据长度限制。', 70, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '自动灵敏度仅在扫描速率<0.01 V/s时有效；启用后手动灵敏度无效，最低自动灵敏度为1e-8 A/V。', 80, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '启用终止电位后，当扫描段数为奇数且初始电位不等于上限/下限电位时，可使末段终止于最终电位。', 90, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '可通过后侧9针D型接口同步记录外部电压信号，如光谱信号；最高扫描速率可能受限。', 100, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CV';


-- -----------------------------
-- 6. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id,
    rule_code,
    rule_name,
    rule_type,
    trigger_phase,
    expression_type,
    expression_content,
    error_message,
    warn_message,
    action_type,
    action_content,
    sort_no,
    status,
    creator,
    modifier,
    is_deleted
)
SELECT
    id,
    'cv_high_low_diff_min',
    '上限下限电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"high_e"},{"var":"low_e"}]},{">=":[{"-":[{"var":"high_e"},{"var":"low_e"}]},0.01]}]}',
    '上限电位与下限电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    10,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_rule (
    method_id,
    rule_code,
    rule_name,
    rule_type,
    trigger_phase,
    expression_type,
    expression_content,
    error_message,
    warn_message,
    action_type,
    action_content,
    sort_no,
    status,
    creator,
    modifier,
    is_deleted
)
SELECT
    id,
    'cv_scan_range_max_13_1',
    '最大扫描范围校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"<=":[{"-":[{"var":"high_e"},{"var":"low_e"}]},13.1]}',
    'CV 最大电位扫描范围不能超过 13.1 V',
    NULL,
    'block',
    NULL,
    20,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_rule (
    method_id,
    rule_code,
    rule_name,
    rule_type,
    trigger_phase,
    expression_type,
    expression_content,
    error_message,
    warn_message,
    action_type,
    action_content,
    sort_no,
    status,
    creator,
    modifier,
    is_deleted
)
SELECT
    id,
    'cv_auto_sens_scan_rate_hint',
    '自动灵敏度适用扫描速率提示',
    'warn',
    'on_submit',
    'jsonlogic',
    '{"and":[{"==":[{"var":"auto_sens"},1]},{">=":[{"var":"scan_rate"},0.01]}]}',
    NULL,
    '自动灵敏度通常仅在扫描速率小于 0.01 V/s 时有效',
    'warn',
    NULL,
    30,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'CV';

INSERT INTO ec_method_rule (
    method_id,
    rule_code,
    rule_name,
    rule_type,
    trigger_phase,
    expression_type,
    expression_content,
    error_message,
    warn_message,
    action_type,
    action_content,
    sort_no,
    status,
    creator,
    modifier,
    is_deleted
)
SELECT
    id,
    'cv_sensitivity_disable_when_auto',
    '自动灵敏度启用时手动灵敏度禁用',
    'show_enable',
    'on_change',
    'jsonlogic',
    '{"if":[{"==":[{"var":"auto_sens"},1]},{"set_disable":["sensitivity"]},{"set_enable":["sensitivity"]}]}',
    NULL,
    NULL,
    'auto_adjust',
    '{"target":"sensitivity","effect":"disable_when_auto_sens"}',
    40,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'CV';
