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
AFTER UPDATE ON ec_device_info
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_device_info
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
-- 0. 方法分类字典（对齐 MethodLibrary MainView categories）
-- =========================================================
DROP TABLE IF EXISTS ec_method_category;

CREATE TABLE ec_method_category (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    category_code        TEXT NOT NULL UNIQUE,      -- voltammetry / step / chrono ...
    category_name_cn     TEXT NOT NULL,             -- 伏安法 / 阶跃法 / 计时法 ...
    sort_no              INTEGER NOT NULL DEFAULT 0,
    status               INTEGER NOT NULL DEFAULT 1,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1))
);

CREATE INDEX idx_ec_method_category_sort_no ON ec_method_category(sort_no);
CREATE INDEX idx_ec_method_category_is_deleted ON ec_method_category(is_deleted);


-- =========================================================
-- 1. 方法主表（系统内置 31 方法模板）
-- =========================================================
DROP TABLE IF EXISTS ec_method;

CREATE TABLE ec_method (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    method_uid        TEXT NOT NULL UNIQUE,         -- UI 展示 ID，如 SYS-001
    method_code       TEXT NOT NULL UNIQUE,         -- 方法编码，如 CV/LSV/DPV/IMP
    method_name_cn    TEXT NOT NULL,                -- 方法中文名
    method_name_en    TEXT,                         -- 方法英文名/缩写
    method_type       TEXT NOT NULL DEFAULT 'system' CHECK (method_type IN ('system', 'custom')),
    category_code     TEXT NOT NULL,                -- 关联 ec_method_category.category_code
    category_name     TEXT NOT NULL,                -- 冗余中文分类，便于列表直出
    icon              TEXT,                         -- 前端图标（activity/lineChart/...）
    description       TEXT,                         -- 方法简介
    param_count       INTEGER NOT NULL DEFAULT 0,   -- 参数项数量（列表卡片展示）
    sort_no           INTEGER NOT NULL DEFAULT 0,   -- 显示顺序
    status            INTEGER NOT NULL DEFAULT 1,   -- 1启用 0停用
    version_no        INTEGER NOT NULL DEFAULT 1,   -- 方法配置版本
    source_doc        TEXT DEFAULT '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx',

    gmt_created       TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified      TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator           TEXT NOT NULL DEFAULT '',
    modifier          TEXT NOT NULL DEFAULT '',
    is_deleted        INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1))
);

CREATE INDEX idx_ec_method_method_uid ON ec_method(method_uid);
CREATE INDEX idx_ec_method_method_type ON ec_method(method_type);
CREATE INDEX idx_ec_method_category_code ON ec_method(category_code);
CREATE INDEX idx_ec_method_category_name ON ec_method(category_name);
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
    rule_type            TEXT NOT NULL,             -- validate/compute/show_enable/warn/auto_adjust
    trigger_phase        TEXT NOT NULL,             -- on_change/on_submit/on_load
    expression_type      TEXT NOT NULL,             -- spel/js/jsonlogic/custom
    expression_content   TEXT NOT NULL,             -- 表达式内容（JsonLogic / DSL）
    error_message        TEXT,                      -- 错误提示
    warn_message         TEXT,                      -- 警告提示
    action_type          TEXT,                      -- block/warn/auto_fill/auto_adjust
    action_content       TEXT,                      -- 动作内容（如 set_disable 目标字段）
    severity             TEXT DEFAULT 'error',      -- error/warn/info
    source_note          TEXT,                      -- 对应 Excel Notes 原文摘要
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
-- 5.1 规则关联参数表（参数间联动/校验依赖）
-- =========================================================
DROP TABLE IF EXISTS ec_method_rule_param;

CREATE TABLE ec_method_rule_param (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    rule_id              INTEGER NOT NULL,
    param_code           TEXT NOT NULL,             -- 关联 ec_param_def.param_code
    param_role           TEXT NOT NULL DEFAULT 'input', -- input/output/condition/target
    remark               TEXT,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (rule_id) REFERENCES ec_method_rule(id),
    UNIQUE (rule_id, param_code, param_role)
);

CREATE INDEX idx_ec_method_rule_param_rule_id ON ec_method_rule_param(rule_id);
CREATE INDEX idx_ec_method_rule_param_param_code ON ec_method_rule_param(param_code);
CREATE INDEX idx_ec_method_rule_param_is_deleted ON ec_method_rule_param(is_deleted);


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
-- 8.1 用户自定义方法（MethodLibrary 自定义方法 / 复制）
-- =========================================================
DROP TABLE IF EXISTS ec_user_method_param_value;
DROP TABLE IF EXISTS ec_user_method;

CREATE TABLE ec_user_method (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    method_uid           TEXT NOT NULL UNIQUE,      -- USR-001
    method_name_cn       TEXT NOT NULL,
    method_name_en       TEXT,
    category_code        TEXT NOT NULL DEFAULT 'custom',
    category_name        TEXT NOT NULL DEFAULT '自定义',
    source_method_id     INTEGER,                   -- 复制来源（ec_method.id），可为空
    description          TEXT,
    icon                 TEXT DEFAULT 'star',
    param_count          INTEGER NOT NULL DEFAULT 0,
    owner_user_id        TEXT NOT NULL DEFAULT 'default',
    status               INTEGER NOT NULL DEFAULT 1,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (source_method_id) REFERENCES ec_method(id)
);

CREATE INDEX idx_ec_user_method_owner ON ec_user_method(owner_user_id);
CREATE INDEX idx_ec_user_method_source ON ec_user_method(source_method_id);
CREATE INDEX idx_ec_user_method_category ON ec_user_method(category_name);
CREATE INDEX idx_ec_user_method_is_deleted ON ec_user_method(is_deleted);


CREATE TABLE ec_user_method_param_value (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    user_method_id       INTEGER NOT NULL,
    param_code           TEXT NOT NULL,
    param_value_text     TEXT,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (user_method_id) REFERENCES ec_user_method(id),
    UNIQUE (user_method_id, param_code)
);

CREATE INDEX idx_ec_user_method_param_user_method_id ON ec_user_method_param_value(user_method_id);
CREATE INDEX idx_ec_user_method_param_param_code ON ec_user_method_param_value(param_code);
CREATE INDEX idx_ec_user_method_param_is_deleted ON ec_user_method_param_value(is_deleted);


-- =========================================================
-- 8.2 用户方法收藏（替代 QSettings 收藏夹）
-- =========================================================
DROP TABLE IF EXISTS ec_user_method_favorite;

CREATE TABLE ec_user_method_favorite (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id              TEXT NOT NULL DEFAULT 'default',
    method_ref           TEXT NOT NULL,             -- SYS-001 / USR-001
    method_kind          TEXT NOT NULL CHECK (method_kind IN ('system', 'custom')),
    sort_no              INTEGER NOT NULL DEFAULT 0,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT '',
    modifier             TEXT NOT NULL DEFAULT '',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    UNIQUE (user_id, method_ref)
);

CREATE INDEX idx_ec_user_method_favorite_user_id ON ec_user_method_favorite(user_id);
CREATE INDEX idx_ec_user_method_favorite_method_ref ON ec_user_method_favorite(method_ref);
CREATE INDEX idx_ec_user_method_favorite_is_deleted ON ec_user_method_favorite(is_deleted);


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
-- 10. ec_method_category
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_category_gmt_modified;

CREATE TRIGGER trg_ec_method_category_gmt_modified
AFTER UPDATE ON ec_method_category
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method_category
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 11. ec_method_rule_param
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_method_rule_param_gmt_modified;

CREATE TRIGGER trg_ec_method_rule_param_gmt_modified
AFTER UPDATE ON ec_method_rule_param
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_method_rule_param
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 12. ec_user_method
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_user_method_gmt_modified;

CREATE TRIGGER trg_ec_user_method_gmt_modified
AFTER UPDATE ON ec_user_method
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_user_method
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 13. ec_user_method_param_value
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_user_method_param_value_gmt_modified;

CREATE TRIGGER trg_ec_user_method_param_value_gmt_modified
AFTER UPDATE ON ec_user_method_param_value
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_user_method_param_value
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;


-- =========================================================
-- 14. ec_user_method_favorite
-- =========================================================
DROP TRIGGER IF EXISTS trg_ec_user_method_favorite_gmt_modified;

CREATE TRIGGER trg_ec_user_method_favorite_gmt_modified
AFTER UPDATE ON ec_user_method_favorite
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE ec_user_method_favorite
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
-- 12. v_method_library_card — 方法库列表（对齐 MainView MlMethodRow）
-- =========================================================
DROP VIEW IF EXISTS v_method_library_card;

CREATE VIEW v_method_library_card AS
SELECT
    m.method_uid           AS id,
    m.method_code,
    m.method_name_cn       AS name,
    m.method_name_en       AS nameEn,
    m.category_name        AS category,
    m.category_code,
    m.method_type          AS type,
    m.description,
    m.param_count          AS parameters,
    m.icon,
    NULL                   AS createdBy,
    NULL                   AS lastModified,
    m.sort_no,
    m.status
FROM v_ec_method m
WHERE m.method_type = 'system'

UNION ALL

SELECT
    u.method_uid           AS id,
    COALESCE(sm.method_code, 'CUSTOM') AS method_code,
    u.method_name_cn       AS name,
    u.method_name_en       AS nameEn,
    u.category_name        AS category,
    u.category_code,
    'custom'               AS type,
    u.description,
    u.param_count          AS parameters,
    u.icon,
    u.creator              AS createdBy,
    u.gmt_modified         AS lastModified,
    1000 + u.id            AS sort_no,
    u.status
FROM ec_user_method u
LEFT JOIN ec_method sm ON u.source_method_id = sm.id
WHERE u.is_deleted = 0;


-- =========================================================
-- 13. v_method_rule_detail — 规则 + 关联参数
-- =========================================================
DROP VIEW IF EXISTS v_method_rule_detail;

CREATE VIEW v_method_rule_detail AS
SELECT
    r.id                   AS rule_id,
    r.method_id,
    m.method_code,
    m.method_uid,
    r.rule_code,
    r.rule_name,
    r.rule_type,
    r.trigger_phase,
    r.expression_type,
    r.expression_content,
    r.error_message,
    r.warn_message,
    r.action_type,
    r.action_content,
    r.severity,
    r.source_note,
    rp.param_code,
    rp.param_role
FROM v_ec_method_rule r
JOIN v_ec_method m ON r.method_id = m.id
LEFT JOIN ec_method_rule_param rp
       ON rp.rule_id = r.id AND rp.is_deleted = 0;

-- CV 参数/规则种子已移至 db/init_dml_cv.sql（需在 init_method_catalog.sql 之后执行）

-- 实验序列表结构见 db/experiment_sequence.ddl.sql 与 db/init_experiment_sequence_dml.sql
