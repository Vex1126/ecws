-- =========================================================
-- 初始化：循环伏安法（CV）参数明细
-- 执行顺序：init_method_catalog.sql 之后
-- =========================================================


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


-- -----------------------------
-- 7. 规则关联参数（CV）
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'high_e', 'input', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_high_low_diff_min';

INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'low_e', 'input', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_high_low_diff_min';

INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'high_e', 'input', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_scan_range_max_13_1';

INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'low_e', 'input', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_scan_range_max_13_1';

INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'auto_sens', 'input', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_auto_sens_scan_rate_hint';

INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'scan_rate', 'input', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_auto_sens_scan_rate_hint';

INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'auto_sens', 'condition', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_sensitivity_disable_when_auto';

INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, 'sensitivity', 'target', 'system', 'system', 0
FROM ec_method_rule r JOIN ec_method m ON r.method_id = m.id
WHERE m.method_code = 'CV' AND r.rule_code = 'cv_sensitivity_disable_when_auto';
