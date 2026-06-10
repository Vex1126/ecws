

-- =========================================================
-- 方法库参数/规则明细种子数据
-- 执行顺序：
--   tables.ddl.sql
--   -> init_method_catalog.sql
--   -> init_dml_cv.sql
--   -> init.dml.sql
--   -> init_dml_remaining_25.sql
-- 31 个系统方法主记录由 init_method_catalog.sql 写入
-- =========================================================

-- =========================================================
-- 初始化：线性扫描伏安法（LSV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    仅插入 LSV 当前需要的参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'final_e',
    '终止电位',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入终止电位',
    '扫描终点电压',
    'LSV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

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
    '起始电压值',
    'LSV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    20000,
    0.000001,
    '请输入扫描速率',
    '电位变化速率',
    'LSV扫描参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'sample_int',
    '采样间隔',
    'Sample Int.',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.000001,
    0.064,
    0.000001,
    '请输入采样间隔',
    '数据采集电压间隔',
    'LSV采样参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '扫描前电极稳定时间',
    'LSV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '电流量程档位',
    'LSV量程参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '扫描速率≤0.01V/s时自动切换量程',
    '勾选/取消',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '扫描速率<0.25V/s时记录外部信号',
    '勾选/取消',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;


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
    SELECT 'init_e'      AS param_code, 'base'        AS group_code, '基础参数' AS group_name, 'basic'    AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10.0 AS method_min, 10.0 AS method_max, 0.001 AS method_step, '0'      AS default_value_text, 'input'  AS ui_component, 'half' AS ui_width, 'V'   AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10'            AS doc_range_raw, '起始电压值'         AS doc_desc_raw, 'LSV基础参数' AS remark
    UNION ALL
    SELECT 'final_e',            'base',       '基础参数',               'basic',        '基础设置',         20, 1,1,1,0,1, -10.0,10.0,0.001, '1',      'input',  'half', 'V',   NULL, NULL, NULL, NULL, NULL, '-10~10',            '扫描终点电压',       'LSV基础参数'
    UNION ALL
    SELECT 'scan_rate',          'scan',       '扫描参数',               'basic',        '基础设置',         30, 1,1,1,0,1, 0.000001,20000,0.000001,'0.1', 'input',  'half', 'V/s', NULL, NULL, NULL, NULL, NULL, '1e-6 - 20000',      '电位变化速率',       'LSV扫描参数'
    UNION ALL
    SELECT 'sample_int',         'acquire',    '采样参数',               'basic',        '基础设置',         40, 1,1,1,0,1, 0.000001,0.064,0.000001,'0.001','input', 'half', 'V',   NULL, NULL, NULL, NULL, NULL, '1e-6 - 0.064',      '数据采集电压间隔',   'LSV采样参数'
    UNION ALL
    SELECT 'quiet_time',         'base',       '基础参数',               'basic',        '基础设置',         50, 0,1,1,0,0, 0,100000,0.1,     '0',      'input',  'half', 'sec', NULL, NULL, NULL, NULL, NULL, '0 - 100000',        '扫描前电极稳定时间', 'LSV基础参数'
    UNION ALL
    SELECT 'sensitivity',        'sensitivity','量程参数',               'advanced',     '高级设置',         60, 0,1,1,1,0, 0.000000000001,0.1,0.000000000001,'1e-6','input','half','A/V',NULL,NULL,NULL,NULL,'{"field":"auto_sens","op":"==","value":"0"}','1e-12 - 0.1','电流量程档位','自动灵敏度启用时手动灵敏度无效'
    UNION ALL
    SELECT 'auto_sens',          'sensitivity','量程参数',               'advanced',     '高级设置',         70, 0,1,1,1,0, NULL,NULL,NULL,   '0',      'switch', 'half', NULL,  NULL, NULL, NULL, NULL, NULL, '勾选/取消',         '扫描速率≤0.01V/s时自动切换量程', '布尔参数'
    UNION ALL
    SELECT 'aux_signal_rec',     'advanced_logic','辅助信号',            'advanced',     '高级设置',         80, 0,1,1,1,0, NULL,NULL,NULL,   '0',      'switch', 'half', NULL,  NULL, NULL, NULL, NULL, NULL, '勾选/取消',         '扫描速率<0.25V/s时记录外部信号', '布尔参数'
) cfg
WHERE m.method_code = 'LSV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1
      FROM ec_method_param x
      WHERE x.method_id = m.id
        AND x.param_def_id = p.id
  );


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
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'LSV'
  AND pd.param_code IN ('auto_sens','aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o
      WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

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
WHERE m.method_code = 'LSV'
  AND pd.param_code IN ('auto_sens','aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o
      WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );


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
SELECT id, 'warning', '初始电位与终止电位差值需≥0.01 V。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '初始电位与终止电位差值需≥0.01 V。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '最大电位扫描范围为 13.1 V。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '最大电位扫描范围为 13.1 V。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '高速扫描时，系统会自动增大采样间隔。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '高速扫描时，系统会自动增大采样间隔。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '自动灵敏度特性：仅当扫描速率<0.01 V/s时激活；启用时手动灵敏度设置无效；最低自动灵敏度为 1e-8 A/V；皮安增强功能不可用。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '自动灵敏度特性：仅当扫描速率<0.01 V/s时激活；启用时手动灵敏度设置无效；最低自动灵敏度为 1e-8 A/V；皮安增强功能不可用。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'tip', '线性极化电阻图可通过“图形 > 特殊图谱”生成。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '线性极化电阻图可通过“图形 > 特殊图谱”生成。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '电位步进规则：扫描速率<1000 V/s时为0.1 mV；5000 V/s时为1 mV；20000 V/s时为4 mV。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '电位步进规则：扫描速率<1000 V/s时为0.1 mV；5000 V/s时为1 mV；20000 V/s时为4 mV。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '采样间隔自适应：扫描速率<1000 V/s时最大1 mV；2000 V/s时最大2 mV；5000 V/s时最大5 mV；20000 V/s时最大20 mV。', 70, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '采样间隔自适应：扫描速率<1000 V/s时最大1 mV；2000 V/s时最大2 mV；5000 V/s时最大5 mV；20000 V/s时最大20 mV。'
  );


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
    'lsv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    10,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'lsv_init_final_diff_min'
  );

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
    'lsv_scan_range_max_13_1',
    '最大扫描范围校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"<=":[{"abs":[{"-":[{"var":"final_e"},{"var":"init_e"}]}]},13.1]}',
    'LSV 最大电位扫描范围不能超过 13.1 V',
    NULL,
    'block',
    NULL,
    20,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'lsv_scan_range_max_13_1'
  );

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
    'lsv_auto_sens_scan_rate_hint',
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
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'lsv_auto_sens_scan_rate_hint'
  );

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
    'lsv_sensitivity_disable_when_auto',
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
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'lsv_sensitivity_disable_when_auto'
  );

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
    'lsv_aux_signal_scan_rate_hint',
    '辅助信号记录适用扫描速率提示',
    'warn',
    'on_submit',
    'jsonlogic',
    '{"and":[{"==":[{"var":"aux_signal_rec"},1]},{">=":[{"var":"scan_rate"},0.25]}]}',
    NULL,
    '辅助信号记录通常建议在扫描速率小于 0.25 V/s 时启用',
    'warn',
    NULL,
    50,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'lsv_aux_signal_scan_rate_hint'
  );

-- =========================================================
-- 初始化：差分脉冲伏安法（DPV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    仅插入 DPV 当前需要的参数定义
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
    '起始电压基准值',
    'DPV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'final_e',
    '终止电位',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入终止电位',
    '扫描终点电压基准',
    'DPV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'incr_e',
    '脉冲电位增量',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入脉冲电位增量',
    '单次脉冲的电位变化量',
    'DPV扫描参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'amplitude',
    '脉冲幅值',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -0.5,
    0.5,
    0.001,
    '请输入脉冲幅值',
    '脉冲电压幅度（叠加于基准电位）',
    'DPV脉冲参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'pulse_width',
    '脉冲宽度',
    'Pulse Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.001,
    10,
    0.001,
    '请输入脉冲宽度',
    '单脉冲持续时间',
    'DPV脉冲参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'sample_width',
    '采样窗宽',
    'Sample Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    10,
    0.0001,
    '请输入采样窗宽',
    '单数据点采集时间窗',
    'DPV采样参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'pulse_period',
    '脉冲周期',
    'Pulse Period',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    50,
    0.01,
    '请输入脉冲周期',
    '脉冲间隔周期/滴汞时间',
    'DPV脉冲参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'quiet_time',
    '静置时间',
    'Quiet Time',
    'decimal',
    's',
    3,
    'input',
    'range',
    0,
    100000,
    0.1,
    '请输入静置时间',
    '脉冲序列启动前稳定时间',
    'DPV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '电流量程档位',
    'DPV量程参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;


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
    SELECT 'init_e'       AS param_code, 'base'        AS group_code, '基础参数' AS group_name, 'basic'    AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10.0 AS method_min, 10.0 AS method_max, 0.001 AS method_step, '0'       AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V'   AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10'             AS doc_range_raw, '起始电压基准值'           AS doc_desc_raw, 'DPV基础参数' AS remark
    UNION ALL
    SELECT 'final_e',              'base',       '基础参数',               'basic',        '基础设置',         20, 1,1,1,0,1, -10.0,10.0,0.001, '1',       'input', 'half', 'V',   NULL, NULL, NULL, NULL, NULL, '-10~10',             '扫描终点电压基准',         'DPV基础参数'
    UNION ALL
    SELECT 'incr_e',               'scan',       '扫描参数',               'basic',        '基础设置',         30, 1,1,1,0,1, 0.001,0.05,0.001, '0.005',   'input', 'half', 'V',   NULL, NULL, NULL, NULL, NULL, '0.001 - 0.05',       '单次脉冲的电位变化量',     'DPV扫描参数'
    UNION ALL
    SELECT 'amplitude',            'pulse',      '脉冲参数',               'basic',        '基础设置',         40, 1,1,1,0,1, -0.5,0.5,0.001,   '0.05',    'input', 'half', 'V',   NULL, NULL, NULL, NULL, NULL, '±0.001 - ±0.5',      '脉冲电压幅度（叠加于基准电位）', 'DPV脉冲参数'
    UNION ALL
    SELECT 'pulse_width',          'pulse',      '脉冲参数',               'basic',        '基础设置',         50, 1,1,1,0,1, 0.001,10,0.001,   '0.05',    'input', 'half', 's',   NULL, NULL, NULL, NULL, NULL, '0.001 - 10',         '单脉冲持续时间',           'DPV脉冲参数'
    UNION ALL
    SELECT 'sample_width',         'acquire',    '采样参数',               'basic',        '基础设置',         60, 1,1,1,0,1, 0.0001,10,0.0001, '0.01',    'input', 'half', 's',   NULL, NULL, NULL, NULL, NULL, '0.0001 - 10',        '单数据点采集时间窗',       'DPV采样参数'
    UNION ALL
    SELECT 'pulse_period',         'pulse',      '脉冲参数',               'basic',        '基础设置',         70, 1,1,1,0,1, 0.01,50,0.01,     '0.2',     'input', 'half', 's',   NULL, NULL, NULL, NULL, NULL, '0.01 - 50',          '脉冲间隔周期/滴汞时间',    'DPV脉冲参数'
    UNION ALL
    SELECT 'quiet_time',           'base',       '基础参数',               'basic',        '基础设置',         80, 0,1,1,0,0, 0,100000,0.1,     '0',       'input', 'half', 's',   NULL, NULL, NULL, NULL, NULL, '0 - 100000',         '脉冲序列启动前稳定时间',   'DPV基础参数'
    UNION ALL
    SELECT 'sensitivity',          'sensitivity','量程参数',               'advanced',     '高级设置',         90, 0,1,1,1,0, 0.000000000001,0.1,0.000000000001,'1e-6','input','half','A/V',NULL,NULL,NULL,NULL,NULL,'1e-12 - 0.1','电流量程档位','DPV量程参数'
) cfg
WHERE m.method_code = 'DPV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1
      FROM ec_method_param x
      WHERE x.method_id = m.id
        AND x.param_def_id = p.id
  );


-- -----------------------------
-- 4. 技术说明表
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
SELECT id, 'warning', '初始电位与终止电位差值需大于等于 0.01 V。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '初始电位与终止电位差值需大于等于 0.01 V。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '脉冲宽度必须小于等于脉冲周期的一半，超出时系统会自动校准。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '脉冲宽度必须小于等于脉冲周期的一半，超出时系统会自动校准。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '采样窗宽必须小于等于脉冲宽度的一半，超出时系统会自动校准。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '采样窗宽必须小于等于脉冲宽度的一半，超出时系统会自动校准。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '当脉冲幅值为负时，脉冲方向与电位扫描方向相反，即形成负向脉冲。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '当脉冲幅值为负时，脉冲方向与电位扫描方向相反，即形成负向脉冲。'
  );


-- -----------------------------
-- 5. 方法规则表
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
    'dpv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    10,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'dpv_init_final_diff_min'
  );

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
    'dpv_pulse_width_half_period',
    '脉冲宽度与脉冲周期约束',
    'compute',
    'on_change',
    'jsonlogic',
    '{">":[{"var":"pulse_width"},{"*":[{"var":"pulse_period"},0.5]}]}',
    NULL,
    '脉冲宽度不能大于脉冲周期的一半，系统将自动校准',
    'auto_adjust',
    '{"target":"pulse_width","formula":"pulse_period * 0.5"}',
    20,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'dpv_pulse_width_half_period'
  );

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
    'dpv_sample_width_half_pulse',
    '采样窗宽与脉冲宽度约束',
    'compute',
    'on_change',
    'jsonlogic',
    '{">":[{"var":"sample_width"},{"*":[{"var":"pulse_width"},0.5]}]}',
    NULL,
    '采样窗宽不能大于脉冲宽度的一半，系统将自动校准',
    'auto_adjust',
    '{"target":"sample_width","formula":"pulse_width * 0.5"}',
    30,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'dpv_sample_width_half_pulse'
  );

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
    'dpv_negative_amplitude_hint',
    '负脉冲方向提示',
    'warn',
    'on_submit',
    'jsonlogic',
    '{"<":[{"var":"amplitude"},0]}',
    NULL,
    '当前设置为负脉冲：脉冲方向将与电位扫描方向相反',
    'warn',
    NULL,
    40,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'dpv_negative_amplitude_hint'
  );

-- =========================================================
-- 初始化：方波伏安法（SWV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    仅插入 SWV 当前需要的参数定义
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
    '起始电压基准',
    'SWV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'final_e',
    '终止电位',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入终止电位',
    '扫描终点基准',
    'SWV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'incr_e',
    '脉冲电位增量',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入脉冲电位增量',
    '每周期基础电位递增值',
    'SWV扫描参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'amplitude',
    '方波幅值',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.5,
    0.001,
    '请输入方波幅值',
    '方波调制电压幅度',
    'SWV方波参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'frequency',
    '频率',
    'Frequency',
    'decimal',
    'Hz',
    3,
    'input',
    'range',
    1,
    100000,
    1,
    '请输入频率',
    '方波调制频率',
    'SWV方波参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'quiet_time',
    '静置时间',
    'Quiet Time',
    'decimal',
    's',
    3,
    'input',
    'range',
    0,
    100000,
    0.1,
    '请输入静置时间',
    '扫描启动前稳定时间',
    'SWV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '电流量程档位',
    'SWV量程参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;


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
    SELECT 'init_e'       AS param_code, 'base'        AS group_code, '基础参数' AS group_name, 'basic'    AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10.0 AS method_min, 10.0 AS method_max, 0.001 AS method_step, '0'       AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V'  AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10'            AS doc_range_raw, '起始电压基准'       AS doc_desc_raw, 'SWV基础参数' AS remark
    UNION ALL
    SELECT 'final_e',              'base',       '基础参数',               'basic',        '基础设置',         20, 1,1,1,0,1, -10.0,10.0,0.001, '1',       'input', 'half', 'V',  NULL, NULL, NULL, NULL, NULL, '-10~10',            '扫描终点基准',       'SWV基础参数'
    UNION ALL
    SELECT 'incr_e',               'scan',       '扫描参数',               'basic',        '基础设置',         30, 1,1,1,0,1, 0.001,0.05,0.001, '0.005',   'input', 'half', 'V',  NULL, NULL, NULL, NULL, NULL, '0.001 - 0.05',      '每周期基础电位递增值', 'SWV扫描参数'
    UNION ALL
    SELECT 'amplitude',            'pulse',      '方波参数',               'basic',        '基础设置',         40, 1,1,1,0,1, 0.001,0.5,0.001,  '0.025',   'input', 'half', 'V',  NULL, NULL, NULL, NULL, NULL, '0.001 - 0.5',       '方波调制电压幅度',   'SWV方波参数'
    UNION ALL
    SELECT 'frequency',            'pulse',      '方波参数',               'basic',        '基础设置',         50, 1,1,1,0,1, 1,100000,1,       '25',      'input', 'half', 'Hz', NULL, NULL, NULL, NULL, NULL, '1 - 100000',        '方波调制频率',       'SWV方波参数'
    UNION ALL
    SELECT 'quiet_time',           'base',       '基础参数',               'basic',        '基础设置',         60, 0,1,1,0,0, 0,100000,0.1,     '0',       'input', 'half', 's',  NULL, NULL, NULL, NULL, NULL, '0 - 100000',        '扫描启动前稳定时间', 'SWV基础参数'
    UNION ALL
    SELECT 'sensitivity',          'sensitivity','量程参数',               'advanced',     '高级设置',         70, 0,1,1,1,0, 0.000000000001,0.1,0.000000000001,'1e-6','input','half','A/V',NULL,NULL,NULL,NULL,NULL,'1e-12 - 0.1','电流量程档位','SWV量程参数'
) cfg
WHERE m.method_code = 'SWV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1
      FROM ec_method_param x
      WHERE x.method_id = m.id
        AND x.param_def_id = p.id
  );


-- -----------------------------
-- 4. 技术说明表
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
SELECT id, 'warning', '初始电位（Init E）和终止电位（Final E）应至少相差 0.01 V。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SWV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '初始电位（Init E）和终止电位（Final E）应至少相差 0.01 V。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '记录正向电流、反向电流和差值电流；可通过“图形 > 图形选项”设置数据显示方式。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SWV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '记录正向电流、反向电流和差值电流；可通过“图形 > 图形选项”设置数据显示方式。'
  );


-- -----------------------------
-- 5. 方法规则表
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
    'swv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    10,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'SWV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'swv_init_final_diff_min'
  );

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
    'swv_frequency_range_check',
    '频率范围校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"frequency"},1]},{"<=":[{"var":"frequency"},100000]}]}',
    '频率必须在 1 ~ 100000 Hz 范围内',
    NULL,
    'block',
    NULL,
    20,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'SWV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'swv_frequency_range_check'
  );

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
    'swv_amplitude_range_check',
    '方波幅值范围校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"amplitude"},0.001]},{"<=":[{"var":"amplitude"},0.5]}]}',
    '方波幅值必须在 0.001 ~ 0.5 V 范围内',
    NULL,
    'block',
    NULL,
    30,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'SWV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'swv_amplitude_range_check'
  );



-- =========================================================
-- 初始化：常规脉冲伏安法（NPV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    仅插入 NPV 当前需要的参数定义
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
    '起始电压基准',
    'NPV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'final_e',
    '终止电位',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入终止电位',
    '扫描终点基准',
    'NPV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'incr_e',
    '脉冲电位增量',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入脉冲电位增量',
    '单次脉冲的电位跃变量',
    'NPV扫描参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'pulse_width',
    '脉冲宽度',
    'Pulse Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.001,
    10,
    0.001,
    '请输入脉冲宽度',
    '脉冲持续作用时间',
    'NPV脉冲参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'sample_width',
    '采样窗宽',
    'Sample Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    10,
    0.0001,
    '请输入采样窗宽',
    '单数据点采集时间窗口',
    'NPV采样参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'pulse_period',
    '脉冲周期',
    'Pulse Period',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    50,
    0.01,
    '请输入脉冲周期',
    '脉冲间隔周期/滴汞时间',
    'NPV脉冲参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'quiet_time',
    '静置时间',
    'Quiet Time',
    'decimal',
    's',
    3,
    'input',
    'range',
    0,
    100000,
    0.1,
    '请输入静置时间',
    '脉冲序列启动前稳定时间',
    'NPV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '电流量程档位',
    'NPV量程参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;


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
    SELECT 'init_e'       AS param_code, 'base'        AS group_code, '基础参数' AS group_name, 'basic'    AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10.0 AS method_min, 10.0 AS method_max, 0.001 AS method_step, '0'      AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10'            AS doc_range_raw, '起始电压基准'         AS doc_desc_raw, 'NPV基础参数' AS remark
    UNION ALL
    SELECT 'final_e',              'base',       '基础参数',               'basic',        '基础设置',         20, 1,1,1,0,1, -10.0,10.0,0.001, '1',      'input', 'half', 'V', NULL, NULL, NULL, NULL, NULL, '-10~10',            '扫描终点基准',       'NPV基础参数'
    UNION ALL
    SELECT 'incr_e',               'scan',       '扫描参数',               'basic',        '基础设置',         30, 1,1,1,0,1, 0.001,0.05,0.001, '0.005',  'input', 'half', 'V', NULL, NULL, NULL, NULL, NULL, '0.001 - 0.05',      '单次脉冲的电位跃变量', 'NPV扫描参数'
    UNION ALL
    SELECT 'pulse_width',          'pulse',      '脉冲参数',               'basic',        '基础设置',         40, 1,1,1,0,1, 0.001,10,0.001,   '0.05',   'input', 'half', 's', NULL, NULL, NULL, NULL, NULL, '0.001 - 10',        '脉冲持续作用时间',   'NPV脉冲参数'
    UNION ALL
    SELECT 'sample_width',         'acquire',    '采样参数',               'basic',        '基础设置',         50, 1,1,1,0,1, 0.0001,10,0.0001, '0.01',   'input', 'half', 's', NULL, NULL, NULL, NULL, NULL, '0.0001 - 10',       '单数据点采集时间窗口', 'NPV采样参数'
    UNION ALL
    SELECT 'pulse_period',         'pulse',      '脉冲参数',               'basic',        '基础设置',         60, 1,1,1,0,1, 0.01,50,0.01,     '0.2',    'input', 'half', 's', NULL, NULL, NULL, NULL, NULL, '0.01 - 50',         '脉冲间隔周期/滴汞时间', 'NPV脉冲参数'
    UNION ALL
    SELECT 'quiet_time',           'base',       '基础参数',               'basic',        '基础设置',         70, 0,1,1,0,0, 0,100000,0.1,     '0',      'input', 'half', 's', NULL, NULL, NULL, NULL, NULL, '0 - 100000',        '脉冲序列启动前稳定时间', 'NPV基础参数'
    UNION ALL
    SELECT 'sensitivity',          'sensitivity','量程参数',               'advanced',     '高级设置',         80, 0,1,1,1,0, 0.000000000001,0.1,0.000000000001,'1e-6','input','half','A/V',NULL,NULL,NULL,NULL,NULL,'1e-12 - 0.1','电流量程档位','NPV量程参数'
) cfg
WHERE m.method_code = 'NPV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1
      FROM ec_method_param x
      WHERE x.method_id = m.id
        AND x.param_def_id = p.id
  );


-- -----------------------------
-- 4. 技术说明表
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
SELECT id, 'warning', '初始电位与终止电位差值应大于等于 0.01 V。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'NPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '初始电位与终止电位差值应大于等于 0.01 V。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '脉冲宽度应小于等于脉冲周期的一半，超限时系统会自动校准脉冲宽度。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'NPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '脉冲宽度应小于等于脉冲周期的一半，超限时系统会自动校准脉冲宽度。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '采样窗宽应小于等于脉冲宽度的一半，超限时系统会自动校准采样窗宽。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'NPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '采样窗宽应小于等于脉冲宽度的一半，超限时系统会自动校准采样窗宽。'
  );


-- -----------------------------
-- 5. 方法规则表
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
    'npv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    10,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'NPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'npv_init_final_diff_min'
  );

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
    'npv_pulse_width_half_period',
    '脉冲宽度与脉冲周期约束',
    'compute',
    'on_change',
    'jsonlogic',
    '{">":[{"var":"pulse_width"},{"*":[{"var":"pulse_period"},0.5]}]}',
    NULL,
    '脉冲宽度不能大于脉冲周期的一半，系统将自动校准',
    'auto_adjust',
    '{"target":"pulse_width","formula":"pulse_period * 0.5"}',
    20,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'NPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'npv_pulse_width_half_period'
  );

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
    'npv_sample_width_half_pulse',
    '采样窗宽与脉冲宽度约束',
    'compute',
    'on_change',
    'jsonlogic',
    '{">":[{"var":"sample_width"},{"*":[{"var":"pulse_width"},0.5]}]}',
    NULL,
    '采样窗宽不能大于脉冲宽度的一半，系统将自动校准',
    'auto_adjust',
    '{"target":"sample_width","formula":"pulse_width * 0.5"}',
    30,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'NPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'npv_sample_width_half_pulse'
  );


-- =========================================================
-- 初始化：阶梯波伏安法（SCV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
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
    '起始电压值',
    'SCV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'final_e',
    '终止电位',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    0.001,
    '请输入终止电位',
    '扫描终点电压',
    'SCV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'incr_e',
    '电位步进值',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入电位步进值',
    '单步电位增量',
    'SCV扫描参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'segments',
    '扫描段数',
    'Segments',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    1000,
    1,
    '请输入扫描段数',
    '电位阶跃次数',
    'SCV扫描参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'sample_width',
    '采样窗宽',
    'Sample Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    50,
    0.0001,
    '请输入采样窗宽',
    '单数据点采样时间窗',
    'SCV采样参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'step_period',
    '阶跃周期',
    'Step Period',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.001,
    50,
    0.001,
    '请输入阶跃周期',
    '电位阶跃持续时间/滴落时间',
    'SCV扫描参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
(
    'quiet_time',
    '静置时间',
    'Quiet Time',
    'decimal',
    's',
    3,
    'input',
    'range',
    0,
    100000,
    0.1,
    '请输入静置时间',
    '扫描前电极稳定时间',
    'SCV基础参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES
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
    '电流量程档位',
    'SCV量程参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;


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
    SELECT 'init_e'      AS param_code, 'base'        AS group_code, '基础参数' AS group_name, 'basic'    AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10.0 AS method_min, 10.0 AS method_max, 0.001 AS method_step, '0'       AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V'   AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10'           AS doc_range_raw, '起始电压值'             AS doc_desc_raw, 'SCV基础参数' AS remark
    UNION ALL
    SELECT 'final_e',             'base',       '基础参数',               'basic',        '基础设置',         20, 1,1,1,0,1, -10.0,10.0,0.001, '1',       'input', 'half', 'V',   NULL, NULL, NULL, NULL, NULL, '-10~10',           '扫描终点电压',           'SCV基础参数'
    UNION ALL
    SELECT 'incr_e',              'scan',       '扫描参数',               'basic',        '基础设置',         30, 1,1,1,0,1, 0.001,0.05,0.001, '0.005',   'input', 'half', 'V',   NULL, NULL, NULL, NULL, NULL, '0.001 - 0.05',     '单步电位增量',           'SCV扫描参数'
    UNION ALL
    SELECT 'segments',            'scan',       '扫描参数',               'basic',        '基础设置',         40, 1,1,1,0,1, 1,1000,1,         '100',     'input', 'half', NULL,  NULL, '^[0-9]+$', '请输入正整数', NULL, NULL, '1 - 1000',          '电位阶跃次数',           'SCV扫描参数'
    UNION ALL
    SELECT 'sample_width',        'acquire',    '采样参数',               'basic',        '基础设置',         50, 1,1,1,0,1, 0.0001,50,0.0001, '0.01',    'input', 'half', 's',   NULL, NULL, NULL, NULL, NULL, '0.0001 - 50',      '单数据点采样时间窗',     'SCV采样参数'
    UNION ALL
    SELECT 'step_period',         'scan',       '扫描参数',               'basic',        '基础设置',         60, 1,1,1,0,1, 0.001,50,0.001,   '0.1',     'input', 'half', 's',   NULL, NULL, NULL, NULL, NULL, '0.001 - 50',       '电位阶跃持续时间/滴落时间', 'SCV扫描参数'
    UNION ALL
    SELECT 'quiet_time',          'base',       '基础参数',               'basic',        '基础设置',         70, 0,1,1,0,0, 0,100000,0.1,     '0',       'input', 'half', 's',   NULL, NULL, NULL, NULL, NULL, '0 - 100000',       '扫描前电极稳定时间',     'SCV基础参数'
    UNION ALL
    SELECT 'sensitivity',         'sensitivity','量程参数',               'advanced',     '高级设置',         80, 0,1,1,1,0, 0.000000000001,0.1,0.000000000001,'1e-6','input','half','A/V',NULL,NULL,NULL,NULL,NULL,'1e-12 - 0.1','电流量程档位','SCV量程参数'
) cfg
WHERE m.method_code = 'SCV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1
      FROM ec_method_param x
      WHERE x.method_id = m.id
        AND x.param_def_id = p.id
  );


-- -----------------------------
-- 4. 技术说明表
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
SELECT id, 'warning', '初始电位与终止电位差值需大于等于 0.01 V。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SCV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '初始电位与终止电位差值需大于等于 0.01 V。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'warning', '采样窗宽应小于等于阶跃周期的一半，超出时系统自动校准。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SCV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '采样窗宽应小于等于阶跃周期的一半，超出时系统自动校准。'
  );

INSERT INTO ec_method_note (
    method_id,
    note_type,
    note_content,
    display_order,
    creator,
    modifier,
    is_deleted
)
SELECT id, 'note', '数据采样固定于每步阶跃末端执行。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SCV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note n
      WHERE n.method_id = ec_method.id
        AND n.note_content = '数据采样固定于每步阶跃末端执行。'
  );


-- -----------------------------
-- 5. 方法规则表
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
    'scv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    10,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'SCV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'scv_init_final_diff_min'
  );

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
    'scv_sample_width_half_step',
    '采样窗宽与阶跃周期约束',
    'compute',
    'on_change',
    'jsonlogic',
    '{">":[{"var":"sample_width"},{"*":[{"var":"step_period"},0.5]}]}',
    NULL,
    '采样窗宽不能大于阶跃周期的一半，系统将自动校准',
    'auto_adjust',
    '{"target":"sample_width","formula":"step_period * 0.5"}',
    20,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'SCV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'scv_sample_width_half_step'
  );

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
    'scv_segments_range_check',
    '扫描段数范围校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"segments"},1]},{"<=":[{"var":"segments"},1000]}]}',
    '扫描段数必须在 1 ~ 1000 范围内',
    NULL,
    'block',
    NULL,
    30,
    1,
    'system',
    'system',
    0
FROM ec_method
WHERE method_code = 'SCV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule r
      WHERE r.method_id = ec_method.id
        AND r.rule_code = 'scv_segments_range_check'
  );


-- =========================================================
-- 规则关联参数（LSV / DPV / SWV / NPV / SCV）
-- =========================================================

-- LSV
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'lsv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role UNION ALL
    SELECT 'lsv_init_final_diff_min', 'final_e', 'input' UNION ALL
    SELECT 'lsv_scan_range_max_13_1', 'init_e', 'input' UNION ALL
    SELECT 'lsv_scan_range_max_13_1', 'final_e', 'input' UNION ALL
    SELECT 'lsv_auto_sens_scan_rate_hint', 'auto_sens', 'input' UNION ALL
    SELECT 'lsv_auto_sens_scan_rate_hint', 'scan_rate', 'input' UNION ALL
    SELECT 'lsv_sensitivity_disable_when_auto', 'auto_sens', 'condition' UNION ALL
    SELECT 'lsv_sensitivity_disable_when_auto', 'sensitivity', 'target' UNION ALL
    SELECT 'lsv_aux_signal_scan_rate_hint', 'aux_signal_rec', 'input' UNION ALL
    SELECT 'lsv_aux_signal_scan_rate_hint', 'scan_rate', 'input'
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'LSV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- DPV
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'dpv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role UNION ALL
    SELECT 'dpv_init_final_diff_min', 'final_e', 'input' UNION ALL
    SELECT 'dpv_pulse_width_half_period', 'pulse_width', 'input' UNION ALL
    SELECT 'dpv_pulse_width_half_period', 'pulse_period', 'input' UNION ALL
    SELECT 'dpv_sample_width_half_pulse', 'sample_width', 'input' UNION ALL
    SELECT 'dpv_sample_width_half_pulse', 'pulse_width', 'input' UNION ALL
    SELECT 'dpv_negative_amplitude_hint', 'amplitude', 'input'
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'DPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- SWV
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'swv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role UNION ALL
    SELECT 'swv_init_final_diff_min', 'final_e', 'input' UNION ALL
    SELECT 'swv_frequency_range_check', 'frequency', 'input' UNION ALL
    SELECT 'swv_amplitude_range_check', 'amplitude', 'input'
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'SWV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- NPV
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'npv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role UNION ALL
    SELECT 'npv_init_final_diff_min', 'final_e', 'input' UNION ALL
    SELECT 'npv_pulse_width_half_period', 'pulse_width', 'input' UNION ALL
    SELECT 'npv_pulse_width_half_period', 'pulse_period', 'input' UNION ALL
    SELECT 'npv_sample_width_half_pulse', 'sample_width', 'input' UNION ALL
    SELECT 'npv_sample_width_half_pulse', 'pulse_width', 'input'
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'NPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- SCV
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'scv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role UNION ALL
    SELECT 'scv_init_final_diff_min', 'final_e', 'input' UNION ALL
    SELECT 'scv_sample_width_half_step', 'sample_width', 'input' UNION ALL
    SELECT 'scv_sample_width_half_step', 'step_period', 'input' UNION ALL
    SELECT 'scv_segments_range_check', 'segments', 'input'
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'SCV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );


-- param_count 同步见 init_dml_remaining_25.sql 末尾（全部 31 法方法）