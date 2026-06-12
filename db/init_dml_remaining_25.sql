-- =========================================================
-- 剩余 25 个系统方法参数/规则种子（由 tools/generate_method_seeds.py 生成）
-- 数据来源：doc/电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx
-- 执行顺序：tables.ddl.sql -> init_method_catalog.sql -> init.dml.sql
-- =========================================================

-- =========================================================
-- 初始化：Tafel图（TAFEL）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    TAFEL 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '起始电压值',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描终点电压',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'incr_e',
    '电位步进值 (V)',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入电位步进值 ',
    '单步电位增量',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sweep_segments',
    '扫描段数',
    'Sweep Segments',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    2,
    1,
    '请输入扫描段数',
    '扫描段数（每段对应半个循环周期）',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'scan_rate',
    '扫描速率 (V/s)',
    'Scan Rate',
    'decimal',
    'V/s',
    6,
    'input',
    'range',
    1e-06,
    0.01,
    0.001,
    '请输入扫描速率 ',
    '电位扫描速率',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    'sec',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '扫描前电极稳定时间',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流量程档位',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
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
    '请输入自动灵敏度',
    '运行中自动切换灵敏度',
    'TAFEL参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '起始电压值' AS doc_desc_raw, 'TAFEL参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描终点电压' AS doc_desc_raw, 'TAFEL参数' AS remark
    UNION ALL
    SELECT 'incr_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.05 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-3 - 0.05' AS doc_range_raw, '单步电位增量' AS doc_desc_raw, 'TAFEL参数' AS remark
    UNION ALL
    SELECT 'sweep_segments' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1 AS method_min, 2 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-2' AS doc_range_raw, '扫描段数（每段对应半个循环周期）' AS doc_desc_raw, 'TAFEL参数' AS remark
    UNION ALL
    SELECT 'scan_rate' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1e-06 AS method_min, 0.01 AS method_max, 0.001 AS method_step, '1e-06' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V/s' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.000001 - 0.01' AS doc_range_raw, '电位扫描速率' AS doc_desc_raw, 'TAFEL参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'sec' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '扫描前电极稳定时间' AS doc_desc_raw, 'TAFEL参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流量程档位' AS doc_desc_raw, 'TAFEL参数' AS remark
    UNION ALL
    SELECT 'auto_sens' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消' AS doc_range_raw, '运行中自动切换灵敏度' AS doc_desc_raw, 'TAFEL参数' AS remark
) cfg
WHERE m.method_code = 'TAFEL'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'TAFEL'
  AND pd.param_code IN ('auto_sens')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'TAFEL'
  AND pd.param_code IN ('auto_sens')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始/终止电位差值需≥0.01 V', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TAFEL'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始/终止电位差值需≥0.01 V'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '腐蚀速率计算可通过分析菜单 > 特殊分析命令执行。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TAFEL'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '腐蚀速率计算可通过分析菜单 > 特殊分析命令执行。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '采样间隔（V）', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TAFEL'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '采样间隔（V）'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '终止电位保持时间（s）', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TAFEL'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '终止电位保持时间（s）'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'tafel_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'TAFEL'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'tafel_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'tafel_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'tafel_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'TAFEL'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：计时电流法（CA）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    CA 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '起始电压值',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'high_e',
    '上限电位 (V)',
    'High E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入上限电位 ',
    '电位阶跃上限',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'low_e',
    '下限电位 (V)',
    'Low E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入下限电位 ',
    '电位阶跃下限',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_pn',
    '初始方向',
    'Init P/N',
    'enum',
    NULL,
    6,
    'select',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入初始方向',
    '首步阶跃方向',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'num_steps',
    '阶跃次数',
    'Number of Steps',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    320,
    1,
    '请输入阶跃次数',
    '电位阶跃总数',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_width',
    '脉冲宽度 (s)',
    'Pulse Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    1000,
    9.999999,
    '请输入脉冲宽度 ',
    '电位脉冲持续时间/滴汞时间',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_interval',
    '采样间隔 (s)',
    'Sample Interval',
    'decimal',
    's',
    6,
    'input',
    'range',
    1e-06,
    10,
    0.1,
    '请输入采样间隔 ',
    '数据采集时间间隔',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '阶跃前电极稳定时间',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流量程档位',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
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
    '请输入辅助信号记录',
    '采样间隔≥0.005s时记录外部信号',
    'CA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '起始电压值' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'high_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '电位阶跃上限' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'low_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '电位阶跃下限' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'init_pn' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '' AS default_value_text, 'select' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '正向/反向' AS doc_range_raw, '首步阶跃方向' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'num_steps' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 320 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 320' AS doc_range_raw, '电位阶跃总数' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'pulse_width' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 1000 AS method_max, 9.999999 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 1000' AS doc_range_raw, '电位脉冲持续时间/滴汞时间' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'sample_interval' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1e-06 AS method_min, 10 AS method_max, 0.1 AS method_step, '1e-06' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.000001 - 10' AS doc_range_raw, '数据采集时间间隔' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '阶跃前电极稳定时间' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流量程档位' AS doc_desc_raw, 'CA参数' AS remark
    UNION ALL
    SELECT 'aux_signal_rec' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消' AS doc_range_raw, '采样间隔≥0.005s时记录外部信号' AS doc_desc_raw, 'CA参数' AS remark
) cfg
WHERE m.method_code = 'CA'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CA'
  AND pd.param_code IN ('aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CA'
  AND pd.param_code IN ('aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '上限/下限电位差值需≥0.001 V（异常值自动校准）', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '上限/下限电位差值需≥0.001 V（异常值自动校准）'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '系统根据初始/上限/下限电位自动校准初始阶跃方向', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '系统根据初始/上限/下限电位自动校准初始阶跃方向'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '最大电位扫描范围：13.1V', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '最大电位扫描范围：13.1V'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '较短的采样间隔会提高数据密度，但同时也会降低信噪比。若早期的瞬态数据点至关重要，则建议采用较短的采样间隔；若更关注后期的数据点，则建议采用较长的采样间隔。不过，每一步骤至少需要采集 100 个数据点。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '较短的采样间隔会提高数据密度，但同时也会降低信噪比。若早期的瞬态数据点至关重要，则建议采用较短的采样间隔；若更关注后期的数据点，则建议采用较长的采样间隔。不过，每一步骤至少需要采集 100 个数据点。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '如果采样间隔短于0.002秒（或在通信端口高速模式下短于0.0005秒），数据将不会实时传输，而是在实验完成后传输。在数据传输期间，电池会关闭，除非使用电池命令启用了运行间电池开启选项。数据点的总数将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '如果采样间隔短于0.002秒（或在通信端口高速模式下短于0.0005秒），数据将不会实时传输，而是在实验完成后传输。在数据传输期间，电池会关闭，除非使用电池命令启用了运行间电池开启选项。数据点的总数将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '如果采样间隔长于0.002秒（或在通信端口高速模式下长于0.0005秒），实验期间数据将实时传输。每一步的数据点数量将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '如果采样间隔长于0.002秒（或在通信端口高速模式下长于0.0005秒），实验期间数据将实时传输。每一步的数据点数量将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '如果采样间隔大于0.005秒，则有可能同时记录外部电压信号（例如光谱信号）和伏安图。请使用后面板上的9针D型连接器进行信号输入。有关引脚分配和信号电平要求，请查阅用户手册', 70, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '如果采样间隔大于0.005秒，则有可能同时记录外部电压信号（例如光谱信号）和伏安图。请使用后面板上的9针D型连接器进行信号输入。有关引脚分配和信号电平要求，请查阅用户手册'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'ca_high_low_diff_min',
    '上限下限电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"high_e"},{"var":"low_e"}]},{">=":[{"-":[{"var":"high_e"},{"var":"low_e"}]},0.01]}]}',
    '上限电位与下限电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '上限电位与下限电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'ca_high_low_diff_min'
  );
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'ca_scan_range_max_13_1',
    '最大扫描范围校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"<=":[{"-":[{"var":"high_e"},{"var":"low_e"}]},13.1]}',
    '最大电位扫描范围不能超过 13.1 V',
    NULL,
    'block',
    NULL,
    'error',
    '最大电位扫描范围不能超过 13.1 V',
    20,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'ca_scan_range_max_13_1'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'ca_high_low_diff_min' AS rule_code, 'high_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ca_high_low_diff_min' AS rule_code, 'low_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ca_scan_range_max_13_1' AS rule_code, 'high_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ca_scan_range_max_13_1' AS rule_code, 'low_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'CA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：计时电量法（CC）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    CC 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '起始电压值',
    'CC参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '阶跃终点电压',
    'CC参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'num_steps',
    '阶跃次数',
    'Number of Steps',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    320,
    1,
    '请输入阶跃次数',
    '电位阶跃总数',
    'CC参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_width',
    '脉冲宽度 (s)',
    'Pulse Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    1000,
    9.999999,
    '请输入脉冲宽度 ',
    '电位脉冲持续时间/滴汞时间',
    'CC参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_interval',
    '采样间隔 (s)',
    'Sample Interval',
    'decimal',
    's',
    6,
    'input',
    'range',
    1e-06,
    10,
    0.1,
    '请输入采样间隔 ',
    '数据采集时间间隔',
    'CC参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '阶跃前电极稳定时间',
    'CC参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度',
    'Sensitivity',
    'decimal',
    'A/V',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入灵敏度',
    '电流量程档位或电荷灵敏度量程',
    'CC参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '起始电压值' AS doc_desc_raw, 'CC参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '阶跃终点电压' AS doc_desc_raw, 'CC参数' AS remark
    UNION ALL
    SELECT 'num_steps' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 320 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 320' AS doc_range_raw, '电位阶跃总数' AS doc_desc_raw, 'CC参数' AS remark
    UNION ALL
    SELECT 'pulse_width' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 1000 AS method_max, 9.999999 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 1000' AS doc_range_raw, '电位脉冲持续时间/滴汞时间' AS doc_desc_raw, 'CC参数' AS remark
    UNION ALL
    SELECT 'sample_interval' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1e-06 AS method_min, 10 AS method_max, 0.1 AS method_step, '1e-06' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.000001 - 10' AS doc_range_raw, '数据采集时间间隔' AS doc_desc_raw, 'CC参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '阶跃前电极稳定时间' AS doc_desc_raw, 'CC参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1 A/V或 1e-9 - 1e-6 C/V' AS doc_range_raw, '电流量程档位或电荷灵敏度量程' AS doc_desc_raw, 'CC参数' AS remark
) cfg
WHERE m.method_code = 'CC'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）和最终电位（Final E）之间至少应相差0.01伏。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）和最终电位（Final E）之间至少应相差0.01伏。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '最大电位步长范围为13.1伏。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '最大电位步长范围为13.1伏。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '可以使用真正的积分器（电荷 - 电压转换器），此时灵敏度为1e - 9至1e - 6库仑/伏。如果电荷超过8e - 6库仑，积分器的电容将放电，新电荷将累加到先前的值上。这使得积分器能够测量更高的电荷。由于这种电容放电，电荷 - 时间曲线可能会出现不连续。这些不连续应可忽略不计，但如果它们对测量有显著影响，可以使用电流 - 电压转换器，并使用软件积分器将电流转换为电荷。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '可以使用真正的积分器（电荷 - 电压转换器），此时灵敏度为1e - 9至1e - 6库仑/伏。如果电荷超过8e - 6库仑，积分器的电容将放电，新电荷将累加到先前的值上。这使得积分器能够测量更高的电荷。由于这种电容放电，电荷 - 时间曲线可能会出现不连续。这些不连续应可忽略不计，但如果它们对测量有显著影响，可以使用电流 - 电压转换器，并使用软件积分器将电流转换为电荷。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '对于计时电量法，电流 - 电压转换器并非理想选择，特别是当早期瞬态数据很重要时，例如在双电层电容或表面反应中。电荷 - 电压转换器（真正的积分器）是更好的选择。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '对于计时电量法，电流 - 电压转换器并非理想选择，特别是当早期瞬态数据很重要时，例如在双电层电容或表面反应中。电荷 - 电压转换器（真正的积分器）是更好的选择。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '如果由于总电荷较高而使用电流 - 电压转换器，较短的采样间隔会增加数据密度，但也会降低信噪比。如果早期瞬态数据很重要，建议使用较短的采样间隔。如果更关注后期的数据点，建议使用较长的采样间隔。但是，除非采样率不允许，否则每一步至少需要1000个数据点。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '如果由于总电荷较高而使用电流 - 电压转换器，较短的采样间隔会增加数据密度，但也会降低信噪比。如果早期瞬态数据很重要，建议使用较短的采样间隔。如果更关注后期的数据点，建议使用较长的采样间隔。但是，除非采样率不允许，否则每一步至少需要1000个数据点。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '如果采样间隔短于0.002秒（或在通信端口高速模式下短于0.0005秒），数据不会实时传输，而是在实验完成后传输。在数据传输期间，电池会关闭，除非使用电池命令启用了运行间电池开启选项。数据点的总数将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '如果采样间隔短于0.002秒（或在通信端口高速模式下短于0.0005秒），数据不会实时传输，而是在实验完成后传输。在数据传输期间，电池会关闭，除非使用电池命令启用了运行间电池开启选项。数据点的总数将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '如果采样间隔长于0.002秒（或在通信端口高速模式下长于0.0005秒），实验期间数据将实时传输。每一步的数据点数量将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。', 70, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '如果采样间隔长于0.002秒（或在通信端口高速模式下长于0.0005秒），实验期间数据将实时传输。每一步的数据点数量将受仪器内存大小（64K个点）的限制。采样间隔可能会自动调整，以使数据点处于合理范围内。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '如果使用电流 - 电压转换器，在实验过程中可能会出现“溢出”警告。这是由电位步进后立即出现的电流瞬态引起的。如果安森图（Q - t^1/2图）的截距（提供有关双电层电容和吸附的信息）不是主要关注的内容，则无需担心此警告。但是，如果肉眼可以观察到数据失真，则应降低灵敏度档位。', 80, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '如果使用电流 - 电压转换器，在实验过程中可能会出现“溢出”警告。这是由电位步进后立即出现的电流瞬态引起的。如果安森图（Q - t^1/2图）的截距（提供有关双电层电容和吸附的信息）不是主要关注的内容，则无需担心此警告。但是，如果肉眼可以观察到数据失真，则应降低灵敏度档位。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在某些情况下，可能需要使用电流/电位转换器（i/E converter）滤波器来减缓系统速度，但要确保滤波器的时间常数（1/截止频率）远小于脉冲宽度。', 90, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在某些情况下，可能需要使用电流/电位转换器（i/E converter）滤波器来减缓系统速度，但要确保滤波器的时间常数（1/截止频率）远小于脉冲宽度。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '为了降低噪声并提高测量精度，建议使用尽可能高的灵敏度档位。', 100, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '为了降低噪声并提高测量精度，建议使用尽可能高的灵敏度档位。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'cc_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'cc_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'cc_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'cc_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'CC'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：差分常规脉冲伏安法（DNPV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    DNPV 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '起始电压基准',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描终点基准',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'incr_e',
    '脉冲电位增量 (V)',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入脉冲电位增量 ',
    '每循环周期电位递增值',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'amplitude',
    '脉冲幅值 (V)',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.5,
    0.01,
    '请输入脉冲幅值 ',
    '阶跃电压幅度',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_width_1',
    '第一脉宽 (s)',
    '1st Pulse Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.001,
    0.02,
    0.001,
    '请输入第一脉宽 ',
    '第一脉冲持续时间',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_width_2',
    '第二脉宽 (s)',
    '2nd Pulse Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.001,
    0.02,
    0.001,
    '请输入第二脉宽 ',
    '第二脉冲持续时间',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_width',
    '采样窗宽 (s)',
    'Sampling Width',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.001,
    0.5,
    0.01,
    '请输入采样窗宽 ',
    '电流信号采集时间窗',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_period',
    '脉冲周期 (s)',
    'Pulse Period',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.05,
    50,
    1,
    '请输入脉冲周期 ',
    '脉冲间隔周期/滴汞时间',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '脉冲序列启动前稳定时间',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流量程档位',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'open_circuit',
    '开路控制',
    'Open Circuit',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入开路控制',
    '第一阶跃保持开路或恒电位状态',
    'DNPV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '起始电压基准' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描终点基准' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'incr_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.05 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.05' AS doc_range_raw, '每循环周期电位递增值' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'amplitude' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.5 AS method_max, 0.01 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.5' AS doc_range_raw, '阶跃电压幅度' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'pulse_width_1' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.02 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.02' AS doc_range_raw, '第一脉冲持续时间' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'pulse_width_2' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.02 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.02' AS doc_range_raw, '第二脉冲持续时间' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'sample_width' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.5 AS method_max, 0.01 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.5' AS doc_range_raw, '电流信号采集时间窗' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'pulse_period' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.05 AS method_min, 50 AS method_max, 1 AS method_step, '0.05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.05 - 50' AS doc_range_raw, '脉冲间隔周期/滴汞时间' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '脉冲序列启动前稳定时间' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流量程档位' AS doc_desc_raw, 'DNPV参数' AS remark
    UNION ALL
    SELECT 'open_circuit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 110 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消' AS doc_range_raw, '第一阶跃保持开路或恒电位状态' AS doc_desc_raw, 'DNPV参数' AS remark
) cfg
WHERE m.method_code = 'DNPV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'DNPV'
  AND pd.param_code IN ('open_circuit')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'DNPV'
  AND pd.param_code IN ('open_circuit')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）和最终电位（Final E）之间至少应相差0.01伏。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DNPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）和最终电位（Final E）之间至少应相差0.01伏。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '脉冲宽度不应超过脉冲周期的一半；否则，系统将自动重新调整脉冲宽度。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DNPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '脉冲宽度不应超过脉冲周期的一半；否则，系统将自动重新调整脉冲宽度。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '采样宽度不应超过脉冲宽度的一半；否则，系统将自动重新调整采样宽度。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DNPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '采样宽度不应超过脉冲宽度的一半；否则，系统将自动重新调整采样宽度。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在微分正常脉冲伏安法中，每个周期包含三个步骤（恒定电位水平）。第一步的电位通常保持在初始电位（Init E），在此电位下不会发生电化学反应。第二步和第三步的电位在每个周期中按增量电位（Incr E）递增，且对于正向（负向）扫描，第三步的电位始终比第二步的电位更正（负），差值为振幅（Amplitude）。每个周期在第二步和第三步结束时进行电流采样，并报告两个电流采样值之差与第二步电位的函数关系。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DNPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在微分正常脉冲伏安法中，每个周期包含三个步骤（恒定电位水平）。第一步的电位通常保持在初始电位（Init E），在此电位下不会发生电化学反应。第二步和第三步的电位在每个周期中按增量电位（Incr E）递增，且对于正向（负向）扫描，第三步的电位始终比第二步的电位更正（负），差值为振幅（Amplitude）。每个周期在第二步和第三步结束时进行电流采样，并报告两个电流采样值之差与第二步电位的函数关系。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'dnpv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'DNPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'dnpv_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'dnpv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'dnpv_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'DNPV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：电流-时间曲线（i-t）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    i-t 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '起始电压基准',
    'i-t参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_interval',
    '采样间隔 (s)',
    'Sample Interval',
    'decimal',
    's',
    6,
    'input',
    'range',
    1e-06,
    50,
    1,
    '请输入采样间隔 ',
    '数据采集时间间隔',
    'i-t参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'run_time',
    '总测量时长 (s)',
    'Run Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.001,
    500000,
    4999.99999,
    '请输入总测量时长 ',
    '实验累计持续时间',
    'i-t参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '阶跃前电极稳定时间',
    'i-t参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'scales_during_run',
    '动态量程分级',
    'Scales During Run',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入动态量程分级',
    '电流显示量程分屏数',
    'i-t参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流量程档位',
    'i-t参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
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
    '请输入辅助信号记录',
    '同步记录外部信号',
    'i-t参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '起始电压基准' AS doc_desc_raw, 'i-t参数' AS remark
    UNION ALL
    SELECT 'sample_interval' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1e-06 AS method_min, 50 AS method_max, 1 AS method_step, '1e-06' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.000001 - 50' AS doc_range_raw, '数据采集时间间隔' AS doc_desc_raw, 'i-t参数' AS remark
    UNION ALL
    SELECT 'run_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.001 AS method_min, 500000 AS method_max, 4999.99999 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 500000' AS doc_range_raw, '实验累计持续时间' AS doc_desc_raw, 'i-t参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '阶跃前电极稳定时间' AS doc_desc_raw, 'i-t参数' AS remark
    UNION ALL
    SELECT 'scales_during_run' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1, 2, 3' AS doc_range_raw, '电流显示量程分屏数' AS doc_desc_raw, 'i-t参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流量程档位' AS doc_desc_raw, 'i-t参数' AS remark
    UNION ALL
    SELECT 'aux_signal_rec' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消' AS doc_range_raw, '同步记录外部信号' AS doc_desc_raw, 'i-t参数' AS remark
) cfg
WHERE m.method_code = 'i-t'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'i-t'
  AND pd.param_code IN ('aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'i-t'
  AND pd.param_code IN ('aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '数据采样间隔应根据实验时长来选择。实验时间越长，采样间隔应越长。较长的采样间隔可实现更多的信号平均，从而减少噪声。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'i-t'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '数据采样间隔应根据实验时长来选择。实验时间越长，采样间隔应越长。较长的采样间隔可实现更多的信号平均，从而减少噪声。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，每当数据超过允许的最大点数时，数据存储间隔会自动加倍。因此，对于意外延长的实验，数据点不会溢出。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'i-t'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，每当数据超过允许的最大点数时，数据存储间隔会自动加倍。因此，对于意外延长的实验，数据点不会溢出。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '“可以同时记录外部电压信号（例如光谱信号）和安培法i-t响应（最小采样间隔可能受限）。使用后面板上的9针D型连接器进行信号输入。有关引脚分配和信号电平要求，请查阅用户手册。”', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'i-t'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '“可以同时记录外部电压信号（例如光谱信号）和安培法i-t响应（最小采样间隔可能受限）。使用后面板上的9针D型连接器进行信号输入。有关引脚分配和信号电平要求，请查阅用户手册。”'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当实验过程中仅显示1个电流刻度时，数据将自动缩放以适应显示。当实验过程中显示2个电流刻度时，它们将分别为满刻度的1/100和1/10。当显示3个电流刻度时，它们将分别为满刻度的1/100、1/10和1/1。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'i-t'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当实验过程中仅显示1个电流刻度时，数据将自动缩放以适应显示。当实验过程中显示2个电流刻度时，它们将分别为满刻度的1/100和1/10。当显示3个电流刻度时，它们将分别为满刻度的1/100、1/10和1/1。'
  );


-- =========================================================
-- 初始化：差分脉冲电流检测（DPA）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    DPA 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '起始电压基准',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cleaning_e',
    '清洁电位 (V)',
    'Cleaning E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入清洁电位 ',
    '电极清洁电压',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cleaning_time',
    '清洁时间 (s)',
    'Cleaning Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    32,
    1e-12,
    '请输入清洁时间 ',
    '电极清洁持续时间',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_e1',
    '脉冲电位1 (V)',
    'Pulse E1',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲电位1 ',
    '第一脉冲电压',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_t1',
    '脉冲时间1 (s)',
    'Pulse T1',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    32,
    1,
    '请输入脉冲时间1 ',
    '第一脉冲持续时间',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_e2',
    '脉冲电位2 (V)',
    'Pulse E2',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲电位2 ',
    '第二脉冲电压',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'pulse_t2',
    '脉冲时间2 (s)',
    'Pulse T2',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    32,
    1,
    '请输入脉冲时间2 ',
    '第二脉冲持续时间',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'num_cycles',
    '循环次数',
    'Number of Cycles',
    'int',
    NULL,
    0,
    'input',
    'range',
    10,
    100000,
    1,
    '请输入循环次数',
    '序列重复次数',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '脉冲序列启动前稳定时间',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'scales_during_run',
    '动态量程分级',
    'Scales During Run',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入动态量程分级',
    '电流显示量程分屏数',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流量程档位',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'open_circ_clean',
    '开路清洁',
    'Open Circ. Clean.',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入开路清洁',
    '清洁阶段保持恒电位或开路状态',
    'DPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '起始电压基准' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'cleaning_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '电极清洁电压' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'cleaning_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 32 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 32' AS doc_range_raw, '电极清洁持续时间' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'pulse_e1' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第一脉冲电压' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'pulse_t1' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.01 AS method_min, 32 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01 - 32' AS doc_range_raw, '第一脉冲持续时间' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'pulse_e2' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第二脉冲电压' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'pulse_t2' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.01 AS method_min, 32 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01 - 32' AS doc_range_raw, '第二脉冲持续时间' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'num_cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 10 AS method_min, 100000 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '10 - 100000' AS doc_range_raw, '序列重复次数' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '脉冲序列启动前稳定时间' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'scales_during_run' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1, 2, 3' AS doc_range_raw, '电流显示量程分屏数' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 110 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流量程档位' AS doc_desc_raw, 'DPA参数' AS remark
    UNION ALL
    SELECT 'open_circ_clean' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 120 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消' AS doc_range_raw, '清洁阶段保持恒电位或开路状态' AS doc_desc_raw, 'DPA参数' AS remark
) cfg
WHERE m.method_code = 'DPA'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'DPA'
  AND pd.param_code IN ('open_circ_clean')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'DPA'
  AND pd.param_code IN ('open_circ_clean')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '实验序列包括清洗步骤、第一个脉冲和第二个脉冲。该序列会重复进行，直到达到总循环次数或实验被用户中断。在清洗步骤中不进行数据采集；如果清洗时间为零，则此步骤将被忽略。对第一个和第二个脉冲进行数据采样，并报告两者之间的差值。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '实验序列包括清洗步骤、第一个脉冲和第二个脉冲。该序列会重复进行，直到达到总循环次数或实验被用户中断。在清洗步骤中不进行数据采集；如果清洗时间为零，则此步骤将被忽略。对第一个和第二个脉冲进行数据采样，并报告两者之间的差值。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '数据采样在脉冲1和脉冲2的后半周期进行。脉冲宽度越长，采样间隔就越长，从而能实现更好的信号平均效果，减少噪声。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '数据采样在脉冲1和脉冲2的后半周期进行。脉冲宽度越长，采样间隔就越长，从而能实现更好的信号平均效果，减少噪声。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，每当数据超过允许的最大点数时，数据存储间隔会自动加倍。因此，对于意外延长的实验，数据点不会溢出。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，每当数据超过允许的最大点数时，数据存储间隔会自动加倍。因此，对于意外延长的实验，数据点不会溢出。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当实验过程中仅显示1个电流刻度时，数据将自动缩放以适应显示。当实验过程中显示2个电流刻度时，它们将分别为满刻度的1/100和1/10。当显示3个电流刻度时，它们将分别为满刻度的1/100、1/10和1/1。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当实验过程中仅显示1个电流刻度时，数据将自动缩放以适应显示。当实验过程中显示2个电流刻度时，它们将分别为满刻度的1/100和1/10。当显示3个电流刻度时，它们将分别为满刻度的1/100、1/10和1/1。'
  );


-- =========================================================
-- 初始化：控制电位电解库仑法（BE）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    BE 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'electrolysis_e',
    '电解电位 (V)',
    'Electrolysis E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电解电位 ',
    'Electrolysis potential',
    'BE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'end_current_ratio',
    '终止电流阈值 (%)',
    'End Current Ratio',
    'string',
    '%',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入终止电流阈值 ',
    'Upper limit of potential step',
    'BE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'data_stor_int',
    '数据存储间隔 (s)',
    'Data Stor. Int.',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    100,
    1,
    '请输入数据存储间隔 ',
    'Data display and storage interval',
    'BE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'preelec_e',
    '前电解电位 (V)',
    'Preelec. E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入前电解电位 ',
    'Preelectrolysis potential',
    'BE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'preelec_t',
    '前电解时间 (s)',
    'Preelec. T.',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    1000000,
    1e-12,
    '请输入前电解时间 ',
    'Preelectrolysis time',
    'BE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'electrolysis_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, 'Electrolysis potential' AS doc_desc_raw, 'BE参数' AS remark
    UNION ALL
    SELECT 'end_current_ratio' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '%' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100%' AS doc_range_raw, 'Upper limit of potential step' AS doc_desc_raw, 'BE参数' AS remark
    UNION ALL
    SELECT 'data_stor_int' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.01 AS method_min, 100 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01 - 100' AS doc_range_raw, 'Data display and storage interval' AS doc_desc_raw, 'BE参数' AS remark
    UNION ALL
    SELECT 'preelec_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, 'Preelectrolysis potential' AS doc_desc_raw, 'BE参数' AS remark
    UNION ALL
    SELECT 'preelec_t' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 1000000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 1000000' AS doc_range_raw, 'Preelectrolysis time' AS doc_desc_raw, 'BE参数' AS remark
) cfg
WHERE m.method_code = 'BE'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '在电解开始前，可进行预电解步骤，此步骤有助于降低残余电流。预电解结束时存在的任何电流均被视为残余电流，并会从总电荷量中扣除，以得出净电荷量。若将预电解时间设为零，则跳过此步骤。您可通过调用“停止”命令随时终止预电解，之后将立即进入常规电解阶段。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在电解开始前，可进行预电解步骤，此步骤有助于降低残余电流。预电解结束时存在的任何电流均被视为残余电流，并会从总电荷量中扣除，以得出净电荷量。若将预电解时间设为零，则跳过此步骤。您可通过调用“停止”命令随时终止预电解，之后将立即进入常规电解阶段。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '实验过程中，灵敏度量程将自动切换。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '实验过程中，灵敏度量程将自动切换。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '电流比是相对于初始电流进行报告的。若数据存储间隔为 1 秒，则初始电流为电解开始后第一秒内的平均电流。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '电流比是相对于初始电流进行报告的。若数据存储间隔为 1 秒，则初始电流为电解开始后第一秒内的平均电流。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '若指定的终止电流比为零，电解将无限期持续进行。为终止实验，需调用“停止”命令。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若指定的终止电流比为零，电解将无限期持续进行。为终止实验，需调用“停止”命令。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '实验期间，数据将以与数据存储相同的速率进行更新（即由数据存储间隔决定）。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '实验期间，数据将以与数据存储相同的速率进行更新（即由数据存储间隔决定）。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '数据采样间隔应根据实验时长来选择。实验时间越长，采样间隔也应越长。较长的采样间隔有助于实现更好的信号平均效果，从而降低噪声干扰。然而，对于薄层电解池，为详细观察电解过程，应选择较短的数据存储时间。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '数据采样间隔应根据实验时长来选择。实验时间越长，采样间隔也应越长。较长的采样间隔有助于实现更好的信号平均效果，从而降低噪声干扰。然而，对于薄层电解池，为详细观察电解过程，应选择较短的数据存储时间。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，一旦数据点数超过允许的最大值，数据存储间隔将自动加倍。如此一来，即使实验意外延长，数据点也不会溢出。', 70, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，一旦数据点数超过允许的最大值，数据存储间隔将自动加倍。如此一来，即使实验意外延长，数据点也不会溢出。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'be_end_current_ratio_zero_warn',
    '终止电流阈值为零提示',
    'warn',
    'on_change',
    'jsonlogic',
    '{"==": [{"var": "end_current_ratio"}, 0]}',
    NULL,
    '终止电流阈值为 0 时电解将持续进行，需手动停止',
    'warn',
    NULL,
    'warn',
    '终止电流阈值为 0 时电解将持续进行，需手动停止',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'be_end_current_ratio_zero_warn'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'be_end_current_ratio_zero_warn' AS rule_code, 'end_current_ratio' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'BE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：扫描-阶跃混合方法（SSF）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    SSF 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sweep_init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '扫描起始电压',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sweep_final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描结束电压',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sweep_scan_rate',
    '扫描速率 (V/s)',
    'Scan Rate',
    'decimal',
    'V/s',
    6,
    'input',
    'range',
    0.0001,
    50,
    1,
    '请输入扫描速率 ',
    '电位变化速率',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_step_e',
    '阶跃电位 (V)',
    'Step E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入阶跃电位 ',
    '电位阶跃目标值',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_step_time',
    '阶跃时间 (s)',
    'Step Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    10000,
    1e-12,
    '请输入阶跃时间 ',
    '电位保持时长',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '阶跃起始电压',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_sweep_sample_int',
    '扫描采样间隔 (V)',
    'Sweep S.I.',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入扫描采样间隔 ',
    '扫描模式电压采样步长',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_step_sample_int',
    '阶跃采样间隔 (s)',
    'Step S.I.',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    1,
    0.01,
    '请输入阶跃采样间隔 ',
    '阶跃模式时间采样间隔',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '电位扫描开始前静置时长',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流检测灵敏度量程',
    'SSF参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'sweep_init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描起始电压' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'sweep_final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描结束电压' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'sweep_scan_rate' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 50 AS method_max, 1 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V/s' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-4 - 50' AS doc_range_raw, '电位变化速率' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'step_step_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '电位阶跃目标值' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'step_step_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 10000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 10000' AS doc_range_raw, '电位保持时长' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'step_init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '阶跃起始电压' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'step_sweep_sample_int' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.05 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.05' AS doc_range_raw, '扫描模式电压采样步长' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'step_step_sample_int' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 1' AS doc_range_raw, '阶跃模式时间采样间隔' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'step_quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '电位扫描开始前静置时长' AS doc_desc_raw, 'SSF参数' AS remark
    UNION ALL
    SELECT 'step_sensitivity' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测灵敏度量程' AS doc_desc_raw, 'SSF参数' AS remark
) cfg
WHERE m.method_code = 'SSF'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若扫描序列（Sweep sequence）的初始电位（Init E）与终止电位（Final E）之间的差值小于 0.01 伏特，则该扫描序列将被忽略。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若扫描序列（Sweep sequence）的初始电位（Init E）与终止电位（Final E）之间的差值小于 0.01 伏特，则该扫描序列将被忽略。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若阶跃序列（Step sequence）的阶跃时间小于 0.001 秒，或其点数少于 3 个，则该阶跃序列将被忽略。对于后一种情况（点数不足），可通过增加阶跃时间或缩短采样间隔来解决。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若阶跃序列（Step sequence）的阶跃时间小于 0.001 秒，或其点数少于 3 个，则该阶跃序列将被忽略。对于后一种情况（点数不足），可通过增加阶跃时间或缩短采样间隔来解决。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若扫描序列的扫描速率小于 0.5 伏特/秒，数据将实时传输并显示。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若扫描序列的扫描速率小于 0.5 伏特/秒，数据将实时传输并显示。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若阶跃序列的采样间隔大于 0.002 秒，数据同样将实时传输并显示。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若阶跃序列的采样间隔大于 0.002 秒，数据同样将实时传输并显示。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）、终止电位（Final E）与阶跃电位（Step E）之间的电位差应小于 13.1 伏特。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）、终止电位（Final E）与阶跃电位（Step E）之间的电位差应小于 13.1 伏特。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'ssf_ssf_potential_span_max',
    '扫描/阶跃电位跨度校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{"<=":[{"abs":[{"-":[{"var":"sweep_final_e"},{"var":"sweep_init_e"}]}]},13.1]},{"<=":[{"abs":[{"-":[{"var":"step_step_e"},{"var":"sweep_init_e"}]}]},13.1]},{"<=":[{"abs":[{"-":[{"var":"step_step_e"},{"var":"sweep_final_e"}]}]},13.1]}]}',
    '扫描/阶跃相关电位之差均不能超过 13.1 V',
    NULL,
    'block',
    NULL,
    'error',
    '扫描/阶跃相关电位之差均不能超过 13.1 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'ssf_ssf_potential_span_max'
  );
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'ssf_sweep_init_final_diff_min',
    '扫描初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"sweep_final_e"},{"var":"sweep_init_e"}]},0.01]},{">=":[{"-":[{"var":"sweep_init_e"},{"var":"sweep_final_e"}]},0.01]}]}',
    '扫描初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '扫描初始电位与终止电位差值必须大于等于 0.01 V',
    20,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'ssf_sweep_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'ssf_ssf_potential_span_max' AS rule_code, 'sweep_init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ssf_ssf_potential_span_max' AS rule_code, 'sweep_final_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ssf_ssf_potential_span_max' AS rule_code, 'step_step_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ssf_sweep_init_final_diff_min' AS rule_code, 'sweep_init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ssf_sweep_init_final_diff_min' AS rule_code, 'sweep_final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'SSF'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：多电位阶跃方法（STEP）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    STEP 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_seq_1_12',
    '阶跃序列 1-12 参数',
    'Step Seq. 1-12',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入阶跃序列 1-12 参数',
    '',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_e',
    '阶跃电位 (V)',
    'Step E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入阶跃电位 ',
    '阶跃目标电压值',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_time',
    '阶跃时间 (s)',
    'Step Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    10000,
    1e-12,
    '请输入阶跃时间 ',
    '电位阶跃保持时长',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '阶跃起始电压',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'no_of_cycles',
    '循环次数',
    'No. of Cycles',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    10000,
    1,
    '请输入循环次数',
    '序列重复执行次数',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'smpl_intv',
    '采样间隔 (s)',
    'Smpl Intv',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    1,
    0.01,
    '请输入采样间隔 ',
    '数据采集时间分辨率',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '阶跃开始前电极静置时长',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流检测灵敏度量程',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'e1_on',
    '工作电极1开关',
    'E1 On',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入工作电极1开关',
    '启用或禁用工作电极1',
    'STEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'step_seq_1_12' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '' AS doc_range_raw, '阶跃序列 1-12 参数' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'step_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '阶跃目标电压值' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'step_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 10000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 10000' AS doc_range_raw, '电位阶跃保持时长' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '阶跃起始电压' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'no_of_cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 10000 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 10000' AS doc_range_raw, '序列重复执行次数' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'smpl_intv' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.0001 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 1' AS doc_range_raw, '数据采集时间分辨率' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '阶跃开始前电极静置时长' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测灵敏度量程' AS doc_desc_raw, 'STEP参数' AS remark
    UNION ALL
    SELECT 'e1_on' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消勾选' AS doc_range_raw, '启用或禁用工作电极1' AS doc_desc_raw, 'STEP参数' AS remark
) cfg
WHERE m.method_code = 'STEP'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'STEP'
  AND pd.param_code IN ('e1_on')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'STEP'
  AND pd.param_code IN ('e1_on')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若阶跃序列中某一阶跃的阶跃时间小于 0.001 秒，或阶跃时间短于其采样间隔，则该阶跃将被忽略。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若阶跃序列中某一阶跃的阶跃时间小于 0.001 秒，或阶跃时间短于其采样间隔，则该阶跃将被忽略。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若阶跃序列的采样间隔大于 0.002 秒，数据将实时传输并显示。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若阶跃序列的采样间隔大于 0.002 秒，数据将实时传输并显示。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若实验结束后需传输数据，且（阶跃时间 × 循环次数 / 采样间隔）的计算结果超过 64K（即 65536），采样间隔将自动增大。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若实验结束后需传输数据，且（阶跃时间 × 循环次数 / 采样间隔）的计算结果超过 64K（即 65536），采样间隔将自动增大。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '再次说明，若采样间隔大于 0.002 秒，数据将实时传输并显示。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '再次说明，若采样间隔大于 0.002 秒，数据将实时传输并显示。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）、终止电位（Final E）与阶跃电位（Step E）之间的电位差应小于 13.1 伏特。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）、终止电位（Final E）与阶跃电位（Step E）之间的电位差应小于 13.1 伏特。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'step_step_time_min_warn',
    '阶跃时间下限提示',
    'warn',
    'on_change',
    'jsonlogic',
    '{"<": [{"var": "step_time"}, 0.001]}',
    NULL,
    '阶跃时间小于 0.001 秒时该步将被忽略',
    'warn',
    NULL,
    'warn',
    '阶跃时间小于 0.001 秒时该步将被忽略',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'step_step_time_min_warn'
  );
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'step_init_step_potential_span_max',
    '初始与阶跃电位跨度校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"<=":[{"abs":[{"-":[{"var":"step_e"},{"var":"init_e"}]}]},13.1]}',
    '初始电位与阶跃电位之差不能超过 13.1 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与阶跃电位之差不能超过 13.1 V',
    20,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'step_init_step_potential_span_max'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'step_step_time_min_warn' AS rule_code, 'step_time' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'step_init_step_potential_span_max' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'step_init_step_potential_span_max' AS rule_code, 'step_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'STEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：电位溶出分析（PSA）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    PSA 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'deposition_e',
    '沉积电位 (V)',
    'Deposition E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入沉积电位 ',
    '电化学沉积工作电压',
    'PSA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'deposit_time',
    '沉积时间 (s)',
    'Deposit. Time',
    'decimal',
    's',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入沉积时间 ',
    '沉积过程持续时间（≈277小时）',
    'PSA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '溶出结束电压（详见注说明）',
    'PSA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'stripping_curr',
    '溶出电流 (A)',
    'Stripping Curr.',
    'decimal',
    'A',
    12,
    'input',
    'range',
    0,
    2,
    1e-12,
    '请输入溶出电流 ',
    '受控溶出电流强度',
    'PSA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_interval',
    '采样间隔 (s)',
    'Sample Interval',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    50,
    1,
    '请输入采样间隔 ',
    '数据采集时间分辨率',
    'PSA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入静置时间 ',
    '数据采集前电极稳定时间',
    'PSA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'deposition_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '电化学沉积工作电压' AS doc_desc_raw, 'PSA参数' AS remark
    UNION ALL
    SELECT 'deposit_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 1,000,000' AS doc_range_raw, '沉积过程持续时间（≈277小时）' AS doc_desc_raw, 'PSA参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '溶出结束电压（详见注说明）' AS doc_desc_raw, 'PSA参数' AS remark
    UNION ALL
    SELECT 'stripping_curr' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 2 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 2' AS doc_range_raw, '受控溶出电流强度' AS doc_desc_raw, 'PSA参数' AS remark
    UNION ALL
    SELECT 'sample_interval' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 50 AS method_max, 1 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 50' AS doc_range_raw, '数据采集时间分辨率' AS doc_desc_raw, 'PSA参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100,000' AS doc_range_raw, '数据采集前电极稳定时间' AS doc_desc_raw, 'PSA参数' AS remark
) cfg
WHERE m.method_code = 'PSA'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若采样间隔小于 0.002 秒，则允许采集总共 64K（即 65536）个数据点。此时的数据密度等于运行时间（Run Time）除以 64000。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若采样间隔小于 0.002 秒，则允许采集总共 64K（即 65536）个数据点。此时的数据密度等于运行时间（Run Time）除以 64000。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若达到设定的终止电位，实验将自动停止。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若达到设定的终止电位，实验将自动停止。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若将受控的剥离电流设为零，则对电极实际上将处于未连接状态。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若将受控的剥离电流设为零，则对电极实际上将处于未连接状态。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若受控的剥离电流小于 1.0e-10 安培，实验过程中将不会有电流流过。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若受控的剥离电流小于 1.0e-10 安培，实验过程中将不会有电流流过。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '您无需担心电流的极性；系统会根据沉积电位和终止电位自动分配电流的极性。正电流和负电流分别对应还原反应和氧化反应。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '您无需担心电流的极性；系统会根据沉积电位和终止电位自动分配电流的极性。正电流和负电流分别对应还原反应和氧化反应。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '一般来说，数据存储间隔应根据实验时长来选择。实验时间越长，数据存储间隔也应相应设置得越长。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '一般来说，数据存储间隔应根据实验时长来选择。实验时间越长，数据存储间隔也应相应设置得越长。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '跟产品科讨论，PSA按照溶出伏安法来做', 70, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '跟产品科讨论，PSA按照溶出伏安法来做'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'psa_stripping_current_zero_warn',
    '溶出电流为零提示',
    'warn',
    'on_change',
    'jsonlogic',
    '{"==": [{"var": "stripping_curr"}, 0]}',
    NULL,
    '溶出电流为 0 时对电极实际上未连接',
    'warn',
    NULL,
    'warn',
    '溶出电流为 0 时对电极实际上未连接',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'psa_stripping_current_zero_warn'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'psa_stripping_current_zero_warn' AS rule_code, 'stripping_curr' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'PSA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：开路电压-时间曲线（OCPT）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    OCPT 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'run_time',
    '运行时间 (s)',
    'Run Time',
    'decimal',
    's',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入运行时间 ',
    '实验总时长（≈138.9小时）',
    'OCPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_interval',
    '采样间隔 (s)',
    'Sample Interval',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0025,
    50,
    1,
    '请输入采样间隔 ',
    '数据采集时间分辨率',
    'OCPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'high_e_limit',
    '电位上限 (V)',
    'High E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位上限 ',
    '施加电压正向极值',
    'OCPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'low_e_limit',
    '电位下限 (V)',
    'Low E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位下限 ',
    '施加电压负向极值',
    'OCPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'run_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 500,000' AS doc_range_raw, '实验总时长（≈138.9小时）' AS doc_desc_raw, 'OCPT参数' AS remark
    UNION ALL
    SELECT 'sample_interval' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0025 AS method_min, 50 AS method_max, 1 AS method_step, '0.0025' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0025 - 50' AS doc_range_raw, '数据采集时间分辨率' AS doc_desc_raw, 'OCPT参数' AS remark
    UNION ALL
    SELECT 'high_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '施加电压正向极值' AS doc_desc_raw, 'OCPT参数' AS remark
    UNION ALL
    SELECT 'low_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '施加电压负向极值' AS doc_desc_raw, 'OCPT参数' AS remark
) cfg
WHERE m.method_code = 'OCPT'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若达到高电位或低电位限制，系统将给出警告。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'OCPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若达到高电位或低电位限制，系统将给出警告。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '一般来说，数据存储间隔应根据实验时长来选择。实验时间越长，数据存储间隔也应设置得越大。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'OCPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '一般来说，数据存储间隔应根据实验时长来选择。实验时间越长，数据存储间隔也应设置得越大。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'ocpt_high_low_limit_diff_min',
    '电位上下限差值最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},{">=":[{"-":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},0.01]}]}',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'OCPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'ocpt_high_low_limit_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'ocpt_high_low_limit_diff_min' AS rule_code, 'high_e_limit' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ocpt_high_low_limit_diff_min' AS rule_code, 'low_e_limit' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'OCPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：交流（ACV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    ACV 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '测试起始电压',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '测试结束电压',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'incr_e',
    '步进电位增量 (V)',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入步进电位增量 ',
    '每步脉冲的电位递增值',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'amplitude',
    '交流振幅 (V)',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.5,
    0.01,
    '请输入交流振幅 ',
    '交流扰动信号幅值',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'frequency',
    '频率 (Hz)',
    'Frequency',
    'decimal',
    'Hz',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入频率 ',
    '交流信号频率（0.1Hz~10kHz）',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_period',
    '采样周期/滴汞时间 (s)',
    'Sample Period',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.1,
    50,
    1,
    '请输入采样周期/滴汞时间 ',
    '数据采样周期（极谱法专用）',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入静置时间 ',
    '激励信号开始前稳定时间',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流检测量程',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'bias_dc_current',
    '直流偏置电流',
    'Bias DC Current',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入直流偏置电流',
    '运行时施加直流电流补偿',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'auto_sens',
    '自动灵敏度切换',
    'Auto Sens',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入自动灵敏度切换',
    '运行时自动调节灵敏度档位',
    'ACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '测试起始电压' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '测试结束电压' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'incr_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.05 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.05' AS doc_range_raw, '每步脉冲的电位递增值' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'amplitude' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.5 AS method_max, 0.01 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.5' AS doc_range_raw, '交流扰动信号幅值' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'frequency' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.1 - 10,000' AS doc_range_raw, '交流信号频率（0.1Hz~10kHz）' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'sample_period' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.1 AS method_min, 50 AS method_max, 1 AS method_step, '0.1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.1 - 50' AS doc_range_raw, '数据采样周期（极谱法专用）' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100,000' AS doc_range_raw, '激励信号开始前稳定时间' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测量程' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'bias_dc_current' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '关/范围/开' AS doc_range_raw, '运行时施加直流电流补偿' AS doc_desc_raw, 'ACV参数' AS remark
    UNION ALL
    SELECT 'auto_sens' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消勾选' AS doc_range_raw, '运行时自动调节灵敏度档位' AS doc_desc_raw, 'ACV参数' AS remark
) cfg
WHERE m.method_code = 'ACV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'ACV'
  AND pd.param_code IN ('auto_sens')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'ACV'
  AND pd.param_code IN ('auto_sens')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）与终止电位（Final E）之间的差值应至少为 0.01 伏特。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）与终止电位（Final E）之间的差值应至少为 0.01 伏特。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '根据频率范围的不同，可能无法生成所请求的交流（AC）频率；在此情况下，系统将应用最接近的可用频率。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '根据频率范围的不同，可能无法生成所请求的交流（AC）频率；在此情况下，系统将应用最接近的可用频率。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '当交流频率为 2 赫兹或更低时，采样周期（Sample Period）参数应至少设置为 2 秒；若未达到此要求，系统将自动调整采样周期。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当交流频率为 2 赫兹或更低时，采样周期（Sample Period）参数应至少设置为 2 秒；若未达到此要求，系统将自动调整采样周期。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '系统支持绝对电流和相位选择电流两种模式。您可以使用“图形”菜单下的“图形选项”命令来指定数据显示选项。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '系统支持绝对电流和相位选择电流两种模式。您可以使用“图形”菜单下的“图形选项”命令来指定数据显示选项。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当直流（DC）电流较大而交流电流较小时，由于直流电流可能导致溢出，因此无法提高灵敏度。当频率相对较低时，此问题更为严重。施加直流电流偏置可允许更高的交流信号放大。为此，系统采用了 16 位数模转换器（DAC）。另一方面，如果预计直流电流不会很大且频率较高，则可能无需施加直流电流偏置。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当直流（DC）电流较大而交流电流较小时，由于直流电流可能导致溢出，因此无法提高灵敏度。当频率相对较低时，此问题更为严重。施加直流电流偏置可允许更高的交流信号放大。为此，系统采用了 16 位数模转换器（DAC）。另一方面，如果预计直流电流不会很大且频率较高，则可能无需施加直流电流偏置。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'acv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'ACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'acv_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'acv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'acv_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'ACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：二次谐波交流（SHACV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    SHACV 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '扫描起始电压',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描结束电压',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'incr_e',
    '电位步进增量 (V)',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.05,
    0.001,
    '请输入电位步进增量 ',
    '每步脉冲的电压变化量',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'amplitude',
    '交流振幅 (V)',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.5,
    0.01,
    '请输入交流振幅 ',
    '叠加的正弦扰动信号幅值',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'frequency',
    '频率 (Hz)',
    'Frequency',
    'decimal',
    'Hz',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入频率 ',
    '交流信号频率（0.1Hz~5kHz）',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_period',
    '采样周期/滴汞时间 (s)',
    'Sample Period',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.1,
    50,
    1,
    '请输入采样周期/滴汞时间 ',
    '数据采集窗口时长（极谱法）',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入静置时间 ',
    '测试开始前电极稳定时间',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流测量量程档位',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'bias_dc_current',
    '直流偏置电流',
    'Bias DC Current',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入直流偏置电流',
    '运行时施加直流补偿电流',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'auto_sens',
    '自动灵敏度调节',
    'Auto Sens',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入自动灵敏度调节',
    '运行时自动优化量程',
    'SHACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描起始电压' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描结束电压' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'incr_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.05 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.05' AS doc_range_raw, '每步脉冲的电压变化量' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'amplitude' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.5 AS method_max, 0.01 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.5' AS doc_range_raw, '叠加的正弦扰动信号幅值' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'frequency' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.1 - 5,000' AS doc_range_raw, '交流信号频率（0.1Hz~5kHz）' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'sample_period' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.1 AS method_min, 50 AS method_max, 1 AS method_step, '0.1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.1 - 50' AS doc_range_raw, '数据采集窗口时长（极谱法）' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100,000' AS doc_range_raw, '测试开始前电极稳定时间' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流测量量程档位' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'bias_dc_current' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '关/量程控制/开' AS doc_range_raw, '运行时施加直流补偿电流' AS doc_desc_raw, 'SHACV参数' AS remark
    UNION ALL
    SELECT 'auto_sens' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消勾选' AS doc_range_raw, '运行时自动优化量程' AS doc_desc_raw, 'SHACV参数' AS remark
) cfg
WHERE m.method_code = 'SHACV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'SHACV'
  AND pd.param_code IN ('auto_sens')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'SHACV'
  AND pd.param_code IN ('auto_sens')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）与终止电位（Final E）之间的差值应至少为 0.01 伏特。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SHACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）与终止电位（Final E）之间的差值应至少为 0.01 伏特。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '根据可用的频率范围，可能无法生成所请求的交流（AC）频率。在此情况下，系统将使用最接近的可用频率。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SHACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '根据可用的频率范围，可能无法生成所请求的交流（AC）频率。在此情况下，系统将使用最接近的可用频率。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '当交流频率设置为 2 赫兹或更低时，采样周期（Sample Period）参数应至少设置为 2 秒。若未满足此条件，系统将自动调整采样周期以确保正常运行。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SHACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当交流频率设置为 2 赫兹或更低时，采样周期（Sample Period）参数应至少设置为 2 秒。若未满足此条件，系统将自动调整采样周期以确保正常运行。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '系统支持绝对电流测量和相位选择电流测量两种模式。您可以使用“图形”菜单下的“图形选项”命令来指定您偏好的数据显示选项。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SHACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '系统支持绝对电流测量和相位选择电流测量两种模式。您可以使用“图形”菜单下的“图形选项”命令来指定您偏好的数据显示选项。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当直流（DC）电流较大而交流电流较小时，由于直流电流可能导致溢出，因此无法进一步提高测量的灵敏度。在相对较低的频率下，此问题更为突出。为缓解这一问题，可以施加一个直流电流偏置，从而允许对交流信号进行更大的放大。为此，系统采用了一个 16 位数模转换器（DAC）。相反，如果预计直流电流不会很大且频率较高，则可能无需施加直流电流偏置。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'SHACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当直流（DC）电流较大而交流电流较小时，由于直流电流可能导致溢出，因此无法进一步提高测量的灵敏度。在相对较低的频率下，此问题更为突出。为缓解这一问题，可以施加一个直流电流偏置，从而允许对交流信号进行更大的放大。为此，系统采用了一个 16 位数模转换器（DAC）。相反，如果预计直流电流不会很大且频率较高，则可能无需施加直流电流偏置。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'shacv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'SHACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'shacv_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'shacv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'shacv_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'SHACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：傅里叶变换交流伏安法（FTACV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    FTACV 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '扫描起始电压',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描结束电压',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'frequency',
    '交流频率 (Hz)',
    'Frequency',
    'decimal',
    'Hz',
    6,
    'input',
    'range',
    0.1,
    50,
    1,
    '请输入交流频率 ',
    '正弦扰动信号频率',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'amplitude',
    '交流振幅 (V)',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.5,
    0.01,
    '请输入交流振幅 ',
    '扰动信号幅值',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'total_data_point',
    '总采样点数',
    'Total Data Point',
    'decimal',
    NULL,
    6,
    'input',
    'range',
    8192,
    65536,
    573.44,
    '请输入总采样点数',
    '单次实验采集数据总量',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'data_points_per_sine',
    '每周期采样点数',
    'Data Points Per Sine',
    'int',
    NULL,
    0,
    'input',
    'range',
    4,
    256,
    1,
    '请输入每周期采样点数',
    '单个正弦周期的数据分辨率',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sweep_segments',
    '扫描段数',
    'Sweep Segments',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    2,
    1,
    '请输入扫描段数',
    '单次扫描/循环扫描模式',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入静置时间 ',
    '测试前电极稳定时间',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流测量量程档位',
    'FTACV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描起始电压' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描结束电压' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'frequency' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.1 AS method_min, 50 AS method_max, 1 AS method_step, '0.1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.1 - 50' AS doc_range_raw, '正弦扰动信号频率' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'amplitude' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.5 AS method_max, 0.01 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.5' AS doc_range_raw, '扰动信号幅值' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'total_data_point' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 8192 AS method_min, 65536 AS method_max, 573.44 AS method_step, '8192.0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '8192 - 65536' AS doc_range_raw, '单次实验采集数据总量' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'data_points_per_sine' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 4 AS method_min, 256 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '4 - 256' AS doc_range_raw, '单个正弦周期的数据分辨率' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'sweep_segments' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1 AS method_min, 2 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-2' AS doc_range_raw, '单次扫描/循环扫描模式' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100,000' AS doc_range_raw, '测试前电极稳定时间' AS doc_desc_raw, 'FTACV参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流测量量程档位' AS doc_desc_raw, 'FTACV参数' AS remark
) cfg
WHERE m.method_code = 'FTACV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）与终止电位（Final E）之间的差值应至少为 0.01 伏特。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'FTACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）与终止电位（Final E）之间的差值应至少为 0.01 伏特。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '对于给定的频率，每个正弦波的数据点越多，采样速率就越快。更快的采样速率将减少噪声（实现更多的信号平均），但会降低数据密度。如果指定的采样速率超过 3 千赫兹（KHz），数据将在实验结束时显示，而非实时显示。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'FTACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '对于给定的频率，每个正弦波的数据点越多，采样速率就越快。更快的采样速率将减少噪声（实现更多的信号平均），但会降低数据密度。如果指定的采样速率超过 3 千赫兹（KHz），数据将在实验结束时显示，而非实时显示。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '总测量时间（以秒为单位）等于总点数除以每个正弦波的点数再除以频率。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'FTACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '总测量时间（以秒为单位）等于总点数除以每个正弦波的点数再除以频率。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '反过来，电位扫描速率等于指定的电位范围除以总测量时间。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'FTACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '反过来，电位扫描速率等于指定的电位范围除以总测量时间。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '使用“图形”菜单下的“图形选项”命令，可以绘制绝对交流电流、直流电流、基波（第一次谐波）、第二次谐波、第三次谐波和第四次谐波分量以及完整的响应频谱图。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'FTACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '使用“图形”菜单下的“图形选项”命令，可以绘制绝对交流电流、直流电流、基波（第一次谐波）、第二次谐波、第三次谐波和第四次谐波分量以及完整的响应频谱图。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'ftacv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'FTACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'ftacv_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'ftacv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'ftacv_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'FTACV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：双差分脉冲电流检测（DDPA）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    DDPA 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'first_dpa_cleaning_e1',
    '清洗电位 E1 (V)',
    'Cleaning E1',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入清洗电位 E1 ',
    '电极清洗电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'first_dpa_cleaning_time',
    '清洗时间(s)',
    'Cleaning Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    32,
    1e-12,
    '请输入清洗时间',
    '电极清洗时长',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'first_dpa_pulse_e1',
    '脉冲电位1(V)',
    'Pulse E1',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲电位1',
    '第一脉冲电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'first_dpa_pulse_t1',
    '脉冲时间1(s)',
    'Pulse T1',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    32,
    1,
    '请输入脉冲时间1',
    '第一脉冲时长',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'first_dpa_pulse_e2',
    '脉冲电位2(V)',
    'Pulse E2',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲电位2',
    '第二脉冲电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'first_dpa_pulse_t2',
    '脉冲时间2(s)',
    'Pulse T2',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    32,
    1,
    '请输入脉冲时间2',
    '第二脉冲时长',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'first_dpa_open_circ_clean',
    '开路清洗',
    'Open Circ. Clean.',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入开路清洗',
    '清洗步骤保持恒定电位或开路电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_cleaning_e2',
    '清洗电位E2(V)',
    'Cleaning E2',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入清洗电位E2',
    '电极清洗电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_cleaning_time',
    '清洗时间(s)',
    'Cleaning Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    32,
    1e-12,
    '请输入清洗时间',
    '电极清洗时长',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_pulse_e1',
    '脉冲电位1(V)',
    'Pulse E1',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲电位1',
    '第一脉冲电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_pulse_t1',
    '脉冲时间1(s)',
    'Pulse T1',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    32,
    1,
    '请输入脉冲时间1',
    '第一脉冲时长',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_pulse_e2',
    '脉冲电位2(V)',
    'Pulse E2',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲电位2',
    '第二脉冲电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_pulse_t2',
    '脉冲时间2(s)',
    'Pulse T2',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    32,
    1,
    '请输入脉冲时间2',
    '第二脉冲时长',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_open_circ_clean',
    '开路清洗',
    'Open Circ. Clean.',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入开路清洗',
    '清洗步骤保持恒定电位或开路电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_init_e',
    '初始电位(V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位',
    '起始电位',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_num_cycles',
    '循环次数',
    'Number of Cycles',
    'int',
    NULL,
    0,
    'input',
    'range',
    10,
    100000,
    1,
    '请输入循环次数',
    '重复循环次数',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_quiet_time',
    '静置时间(s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间',
    '电位脉冲开始前的静置时间',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_scales_during_run',
    '实时显示量程',
    'Scales During Run',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入实时显示量程',
    '电流显示量程数量',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'second_dpa_sensitivity',
    '灵敏度(A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度',
    '电流灵敏度标度',
    'DDPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'first_dpa_cleaning_e1' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '电极清洗电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'first_dpa_cleaning_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 32 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0-32' AS doc_range_raw, '电极清洗时长' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'first_dpa_pulse_e1' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第一脉冲电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'first_dpa_pulse_t1' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.01 AS method_min, 32 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01-32' AS doc_range_raw, '第一脉冲时长' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'first_dpa_pulse_e2' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第二脉冲电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'first_dpa_pulse_t2' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.01 AS method_min, 32 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01-32' AS doc_range_raw, '第二脉冲时长' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'first_dpa_open_circ_clean' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消勾选' AS doc_range_raw, '清洗步骤保持恒定电位或开路电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_cleaning_e2' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '电极清洗电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_cleaning_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 32 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0-32' AS doc_range_raw, '电极清洗时长' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_pulse_e1' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第一脉冲电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_pulse_t1' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 110 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.01 AS method_min, 32 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01-32' AS doc_range_raw, '第一脉冲时长' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_pulse_e2' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 120 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第二脉冲电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_pulse_t2' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 130 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.01 AS method_min, 32 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01-32' AS doc_range_raw, '第二脉冲时长' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_open_circ_clean' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 140 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消勾选' AS doc_range_raw, '清洗步骤保持恒定电位或开路电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 150 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '起始电位' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_num_cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 160 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 10 AS method_min, 100000 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '10-100000' AS doc_range_raw, '重复循环次数' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 170 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0-100000' AS doc_range_raw, '电位脉冲开始前的静置时间' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_scales_during_run' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 180 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1,2,3' AS doc_range_raw, '电流显示量程数量' AS doc_desc_raw, 'DDPA参数' AS remark
    UNION ALL
    SELECT 'second_dpa_sensitivity' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 190 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-12-0.1' AS doc_range_raw, '电流灵敏度标度' AS doc_desc_raw, 'DDPA参数' AS remark
) cfg
WHERE m.method_code = 'DDPA'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'DDPA'
  AND pd.param_code IN ('first_dpa_open_circ_clean','second_dpa_open_circ_clean')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'DDPA'
  AND pd.param_code IN ('first_dpa_open_circ_clean','second_dpa_open_circ_clean')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '实验流程依次包括首次DPA清洗、第一次脉冲、第二次脉冲，随后进行第二次DPA清洗、第三次脉冲和第四次脉冲。此流程会重复进行，直至达到设定的总循环次数，或由用户手动中断实验。在清洗步骤期间不进行数据采集；若清洗时间设为零，则跳过该清洗步骤。系统会对第一次和第二次脉冲的数据进行采样，并报告两者的差值。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DDPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '实验流程依次包括首次DPA清洗、第一次脉冲、第二次脉冲，随后进行第二次DPA清洗、第三次脉冲和第四次脉冲。此流程会重复进行，直至达到设定的总循环次数，或由用户手动中断实验。在清洗步骤期间不进行数据采集；若清洗时间设为零，则跳过该清洗步骤。系统会对第一次和第二次脉冲的数据进行采样，并报告两者的差值。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '数据采样在第一次和第二次脉冲的后半个周期内进行。脉冲宽度越长，采样间隔也就越长，这有助于实现更好的信号平均效果，从而降低噪声干扰。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DDPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '数据采样在第一次和第二次脉冲的后半个周期内进行。脉冲宽度越长，采样间隔也就越长，这有助于实现更好的信号平均效果，从而降低噪声干扰。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，一旦数据点数超过允许的最大值，数据存储间隔将自动加倍。如此一来，即使实验意外延长，数据点也不会溢出。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DDPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，一旦数据点数超过允许的最大值，数据存储间隔将自动加倍。如此一来，即使实验意外延长，数据点也不会溢出。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当运行过程中仅显示一个电流量程时，数据将自动按比例缩放以适应显示。若显示两个电流量程，它们将分别为满量程的 1/100 和 1/10。若显示三个电流量程，则分别为满量程的 1/100、1/10 和 1/1（即满量程）。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DDPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当运行过程中仅显示一个电流量程时，数据将自动按比例缩放以适应显示。若显示两个电流量程，它们将分别为满量程的 1/100 和 1/10。若显示三个电流量程，则分别为满量程的 1/100、1/10 和 1/1（即满量程）。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若要指定显示首次DPA清洗、第二次DPA清洗或两者数据的选项，可使用“图形”菜单下的“图形选项”命令。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'DDPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若要指定显示首次DPA清洗、第二次DPA清洗或两者数据的选项，可使用“图形”菜单下的“图形选项”命令。'
  );


-- =========================================================
-- 初始化：三脉冲电流检测（TPA）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    TPA 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'e1',
    '脉冲1电位 (V)',
    'E1',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲1电位 ',
    '第一脉冲目标电压',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'duration_1',
    '脉冲1时长 (s)',
    'Duration 1',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    32,
    1e-12,
    '请输入脉冲1时长 ',
    '第一脉冲持续时间',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'open_circuit',
    '开路模式',
    'Open Circuit',
    'bool',
    NULL,
    NULL,
    'switch',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入开路模式',
    '脉冲1保持开路/恒定电位',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'e2',
    '脉冲2电位 (V)',
    'E2',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲2电位 ',
    '第二脉冲目标电压',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'duration_2',
    '脉冲2时长 (s)',
    'Duration 2',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    32,
    1e-12,
    '请输入脉冲2时长 ',
    '第二脉冲持续时间',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'e3',
    '脉冲3电位 (V)',
    'E3',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入脉冲3电位 ',
    '第三脉冲目标电压',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'duration_3',
    '脉冲3时长 (s)',
    'Duration 3',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.01,
    32,
    1,
    '请输入脉冲3时长 ',
    '第三脉冲持续时间（必须>0）',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'incr_e',
    '电位递增值 (V)',
    'Incr E',
    'decimal',
    'V',
    12,
    'input',
    'range',
    0,
    0.02,
    1e-12,
    '请输入电位递增值 ',
    '第三脉冲步进式电压增量',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '静置阶段起始电压',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描结束电压',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'num_cycles',
    '循环次数',
    'Number of Cycles',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入循环次数',
    '脉冲序列重复执行次数',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    'sec',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入静置时间 ',
    '数据采集前电极稳定时间',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'scales_during_run',
    '实时显示量程数',
    'Scales During Run',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入实时显示量程数',
    '电流显示量程数量',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流检测量程档位',
    'TPA参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'e1' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第一脉冲目标电压' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'duration_1' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 32 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 32' AS doc_range_raw, '第一脉冲持续时间' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'open_circuit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消勾选' AS doc_range_raw, '脉冲1保持开路/恒定电位' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'e2' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第二脉冲目标电压' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'duration_2' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 32 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 32' AS doc_range_raw, '第二脉冲持续时间' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'e3' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '第三脉冲目标电压' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'duration_3' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.01 AS method_min, 32 AS method_max, 1 AS method_step, '0.01' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.01 - 32' AS doc_range_raw, '第三脉冲持续时间（必须>0）' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'incr_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0 AS method_min, 0.02 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 0.02' AS doc_range_raw, '第三脉冲步进式电压增量' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '静置阶段起始电压' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描结束电压' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'num_cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 110 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '10 - 100,000' AS doc_range_raw, '脉冲序列重复执行次数' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 120 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'sec' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100,000' AS doc_range_raw, '数据采集前电极稳定时间' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'scales_during_run' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 130 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1, 2, 3' AS doc_range_raw, '电流显示量程数量' AS doc_desc_raw, 'TPA参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 140 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测量程档位' AS doc_desc_raw, 'TPA参数' AS remark
) cfg
WHERE m.method_code = 'TPA'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'TPA'
  AND pd.param_code IN ('open_circuit')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'TPA'
  AND pd.param_code IN ('open_circuit')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );



-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '实验序列包含三个脉冲。该序列会重复进行，直至达到总循环次数，或由用户中断实验。前两个脉冲期间不进行数据采集，这两个脉冲用于清洁电极；仅在第三个脉冲期间采集数据。若第一个或第二个脉冲的时长为零，则对应的步骤将被忽略。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '实验序列包含三个脉冲。该序列会重复进行，直至达到总循环次数，或由用户中断实验。前两个脉冲期间不进行数据采集，这两个脉冲用于清洁电极；仅在第三个脉冲期间采集数据。若第一个或第二个脉冲的时长为零，则对应的步骤将被忽略。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '若增量电位不为零，实验将从 E₃ 开始，在最终电位（Final E）结束。E₃ 与最终电位（Final E）之间应至少相差 0.01 V，此时循环次数将不起作用。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若增量电位不为零，实验将从 E₃ 开始，在最终电位（Final E）结束。E₃ 与最终电位（Final E）之间应至少相差 0.01 V，此时循环次数将不起作用。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '数据采集在第三个脉冲的后半个周期内进行。脉冲宽度越长，采样间隔就越长，这有助于实现更好的信号平均，并降低噪声。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '数据采集在第三个脉冲的后半个周期内进行。脉冲宽度越长，采样间隔就越长，这有助于实现更好的信号平均，并降低噪声。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，一旦数据超过允许的最大点数，数据存储间隔将自动加倍。因此，即使实验时间意外延长，数据点也不会溢出。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，一旦数据超过允许的最大点数，数据存储间隔将自动加倍。因此，即使实验时间意外延长，数据点也不会溢出。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当运行过程中仅显示 1 个电流量程时，数据将自动按比例缩放以适应显示。当运行过程中显示 2 个电流量程时，它们将分别为满量程的 1/100 和 1/10。当显示 3 个电流量程时，它们将分别为满量程的 1/100、1/10 和 1/1（即满量程本身）。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当运行过程中仅显示 1 个电流量程时，数据将自动按比例缩放以适应显示。当运行过程中显示 2 个电流量程时，它们将分别为满量程的 1/100 和 1/10。当显示 3 个电流量程时，它们将分别为满量程的 1/100、1/10 和 1/1（即满量程本身）。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'tpa_e3_final_diff_min',
    'E3与终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"e3"}]},0.01]},{">=":[{"-":[{"var":"e3"},{"var":"final_e"}]},0.01]}]}',
    'E3 与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    'E3 与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'tpa_e3_final_diff_min'
  );
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'tpa_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    20,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'tpa_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'tpa_e3_final_diff_min' AS rule_code, 'e3' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'tpa_e3_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'tpa_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'tpa_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'TPA'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：积分脉冲电流检测（IPAD）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    IPAD 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step1_start_start_e',
    '起始电位 (V)',
    'Start E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -3.276,
    3.276,
    1e-12,
    '请输入起始电位 ',
    '恒电位起始值',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step1_start_hold_time',
    '保持时间 (s)',
    'Hold Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.05,
    1,
    0.01,
    '请输入保持时间 ',
    '电位保持时长（末10ms电流积分）',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step2_for_scan_peak_e',
    '峰值电位 (V)',
    'Peak E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -3.276,
    3.276,
    1e-12,
    '请输入峰值电位 ',
    '扫描终点（起始电位→峰值电位）',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step2_for_scan_scan_time',
    '扫描时间 (s)',
    'Scan Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.15,
    1,
    0.01,
    '请输入扫描时间 ',
    '扫描时长（持续电流积分）',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step3_rev_scan_return_e',
    '回扫电位 (V)',
    'Return E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -3.276,
    3.276,
    1e-12,
    '请输入回扫电位 ',
    '扫描终点（峰值电位→回扫电位）',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step3_rev_scan_scan_time',
    '扫描时间 (s)',
    'Scan Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.15,
    1,
    0.01,
    '请输入扫描时间 ',
    '扫描时长（持续电流积分）',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step4_hold_hold_e',
    '保持电位 (V)',
    'Hold E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -3.276,
    3.276,
    1e-12,
    '请输入保持电位 ',
    '恒电位值',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step4_hold_hold_time',
    '保持时间 (s)',
    'Hold Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.05,
    1,
    0.01,
    '请输入保持时间 ',
    '电位保持时长（前10ms电流积分）',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step5_oxidation_oxd_e',
    '氧化电位 (V)',
    'Oxd E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -3.276,
    3.276,
    1e-12,
    '请输入氧化电位 ',
    '电极氧化活化电位',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step5_oxidation_oxd_time',
    '氧化时间 (s)',
    'Oxd Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.05,
    1,
    0.01,
    '请输入氧化时间 ',
    '氧化处理时长',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step6_reduction_red_e',
    '还原电位 (V)',
    'Red E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -3.276,
    3.276,
    1e-12,
    '请输入还原电位 ',
    '电极还原活化电位',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step6_reduction_red_time',
    '还原时间 (s)',
    'Red Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.05,
    1,
    0.01,
    '请输入还原时间 ',
    '还原处理时长',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step6_reduction_global',
    '全局参数',
    'Global',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入全局参数',
    '',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step6_reduction_num_cycles',
    '循环次数',
    'Number of Cycles',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入循环次数',
    '六步序列重复次数（2¹⁶精度）',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step6_reduction_quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入静置时间 ',
    '序列开始前电极稳定时间',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step6_reduction_sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流检测量程档位',
    'IPAD参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'step1_start_start_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -3.276 AS method_min, 3.276 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-3.276~+3.276' AS doc_range_raw, '恒电位起始值' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step1_start_hold_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.05 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.05 - 1' AS doc_range_raw, '电位保持时长（末10ms电流积分）' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step2_for_scan_peak_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -3.276 AS method_min, 3.276 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-3.276~+3.276' AS doc_range_raw, '扫描终点（起始电位→峰值电位）' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step2_for_scan_scan_time' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.15 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.15' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.15 - 1' AS doc_range_raw, '扫描时长（持续电流积分）' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step3_rev_scan_return_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, -3.276 AS method_min, 3.276 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-3.276~+3.276' AS doc_range_raw, '扫描终点（峰值电位→回扫电位）' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step3_rev_scan_scan_time' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.15 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.15' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.15 - 1' AS doc_range_raw, '扫描时长（持续电流积分）' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step4_hold_hold_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -3.276 AS method_min, 3.276 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-3.276~+3.276' AS doc_range_raw, '恒电位值' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step4_hold_hold_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.05 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.05 - 1' AS doc_range_raw, '电位保持时长（前10ms电流积分）' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step5_oxidation_oxd_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -3.276 AS method_min, 3.276 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-3.276~+3.276' AS doc_range_raw, '电极氧化活化电位' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step5_oxidation_oxd_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.05 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.05 - 1' AS doc_range_raw, '氧化处理时长' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step6_reduction_red_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 110 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -3.276 AS method_min, 3.276 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-3.276~+3.276' AS doc_range_raw, '电极还原活化电位' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step6_reduction_red_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 120 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.05 AS method_min, 1 AS method_max, 0.01 AS method_step, '0.05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.05 - 1' AS doc_range_raw, '还原处理时长' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step6_reduction_global' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 130 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '' AS doc_range_raw, '全局参数' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step6_reduction_num_cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 140 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '5 - 65,535' AS doc_range_raw, '六步序列重复次数（2¹⁶精度）' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step6_reduction_quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 150 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100,000' AS doc_range_raw, '序列开始前电极稳定时间' AS doc_desc_raw, 'IPAD参数' AS remark
    UNION ALL
    SELECT 'step6_reduction_sensitivity' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 160 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测量程档位' AS doc_desc_raw, 'IPAD参数' AS remark
) cfg
WHERE m.method_code = 'IPAD'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '实验序列包含一个恒定的起始电位、正向电位扫描、反向电位扫描、保持电位、氧化电位以及还原电位。该序列将重复进行，直至达到预设的总循环次数，或由用户手动中断。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IPAD'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '实验序列包含一个恒定的起始电位、正向电位扫描、反向电位扫描、保持电位、氧化电位以及还原电位。该序列将重复进行，直至达到预设的总循环次数，或由用户手动中断。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在起始电位、正向扫描和反向扫描的最后10毫秒期间，以及保持电位的前10毫秒期间，会对电流进行采样。随后，会对这些电流值进行积分处理并记录报告。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IPAD'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在起始电位、正向扫描和反向扫描的最后10毫秒期间，以及保持电位的前10毫秒期间，会对电流进行采样。随后，会对这些电流值进行积分处理并记录报告。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，若数据量超出允许的最大点数，数据存储间隔将自动加倍。这一机制确保了即便实验时间意外延长，数据点也不会发生溢出。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IPAD'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，若数据量超出允许的最大点数，数据存储间隔将自动加倍。这一机制确保了即便实验时间意外延长，数据点也不会发生溢出。'
  );


-- =========================================================
-- 初始化：流体力学调制伏安法（HMV）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    HMV 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '扫描起始电压',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描结束电压',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'incr_e',
    '步进电位增量 (V)',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.02,
    0.001,
    '请输入步进电位增量 ',
    '每步电压变化量',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'rot_rate',
    '旋转速率 (rpm)',
    'Rot. Rate',
    'decimal',
    'rpm',
    12,
    'input',
    'range',
    0,
    10000,
    1e-12,
    '请输入旋转速率 ',
    '电极中心转速',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'modul_freq',
    '调制频率 (Hz)',
    'Modul Freq.',
    'decimal',
    'Hz',
    6,
    'input',
    'range',
    1,
    5,
    0.1,
    '请输入调制频率 ',
    '转速调制信号频率',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'modul_amp',
    '调制振幅 (rpm)',
    'Modul Amp.',
    'decimal',
    'rpm',
    12,
    'input',
    'range',
    0,
    3600,
    1e-12,
    '请输入调制振幅 ',
    '转速调制幅度（详见注说明）',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '测试开始前电极稳定时间',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流检测量程档位',
    'HMV参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描起始电压' AS doc_desc_raw, 'HMV参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描结束电压' AS doc_desc_raw, 'HMV参数' AS remark
    UNION ALL
    SELECT 'incr_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.02 AS method_max, 0.001 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.02' AS doc_range_raw, '每步电压变化量' AS doc_desc_raw, 'HMV参数' AS remark
    UNION ALL
    SELECT 'rot_rate' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 10000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'rpm' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 10000' AS doc_range_raw, '电极中心转速' AS doc_desc_raw, 'HMV参数' AS remark
    UNION ALL
    SELECT 'modul_freq' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 5 AS method_max, 0.1 AS method_step, '1.0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-5' AS doc_range_raw, '转速调制信号频率' AS doc_desc_raw, 'HMV参数' AS remark
    UNION ALL
    SELECT 'modul_amp' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 3600 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'rpm' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 3600' AS doc_range_raw, '转速调制幅度（详见注说明）' AS doc_desc_raw, 'HMV参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '测试开始前电极稳定时间' AS doc_desc_raw, 'HMV参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测量程档位' AS doc_desc_raw, 'HMV参数' AS remark
) cfg
WHERE m.method_code = 'HMV'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电位（Init E）与最终电位（Final E）之间的差值应至少为 0.01 V。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'HMV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电位（Init E）与最终电位（Final E）之间的差值应至少为 0.01 V。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在流体动力学调制过程中，实际旋转速率由公式 ω1/2​=ω01/2​+Δω1/2sin(σt) 给出。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'HMV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在流体动力学调制过程中，实际旋转速率由公式 ω1/2​=ω01/2​+Δω1/2sin(σt) 给出。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '调制函数是一种周期性波形，其调制频率为 σ，但波形比正弦波更为复杂。旋转速率会在 ω0​（基础旋转速率）附近振荡，然而这种振荡的振幅并非对称。输入参数 Δω（调制频率相关参数）并非真正代表振幅，而是上述公式中 Δω1/2 的平方。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'HMV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '调制函数是一种周期性波形，其调制频率为 σ，但波形比正弦波更为复杂。旋转速率会在 ω0​（基础旋转速率）附近振荡，然而这种振荡的振幅并非对称。输入参数 Δω（调制频率相关参数）并非真正代表振幅，而是上述公式中 Δω1/2 的平方。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'hmv_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'HMV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'hmv_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'hmv_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'hmv_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'HMV'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：交流阻抗测量（IMP）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    IMP 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '测试基准电压',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'high_freq',
    '高频上限 (Hz)',
    'High Freq.',
    'decimal',
    'Hz',
    6,
    'input',
    'range',
    0.0001,
    2000000,
    19999.999999,
    '请输入高频上限 ',
    '频率扫描最高值（2MHz）',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'low_freq',
    '低频下限 (Hz)',
    'Low Freq.',
    'decimal',
    'Hz',
    6,
    'input',
    'range',
    1e-05,
    100000,
    1000,
    '请输入低频下限 ',
    '频率扫描最低值（0.00001Hz）',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'amplitude',
    '交流振幅 (V)',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    1e-05,
    0.7,
    0.01,
    '请输入交流振幅 ',
    '扰动信号幅值',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '激励开始前电极稳定时间',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity_scale',
    '灵敏度量程模式',
    'Sensitivity Scale',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入灵敏度量程模式',
    '灵敏度档位控制方式',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'meas_mode',
    '高频测量模式',
    'Meas. Mode',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入高频测量模式',
    '>100Hz频段的测量技术选择',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'avrg_high',
    '平均因子 (1k-1MHz)',
    'Avrg',
    'int',
    '1K-1M Hz',
    0,
    'input',
    'range',
    0.1,
    4,
    1,
    '请输入平均因子 ',
    '高频区信号平均强度',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'avrg_low',
    '平均因子 (1-999Hz)',
    'Avrg',
    'int',
    '1-999 Hz',
    0,
    'input',
    'range',
    1,
    256,
    1,
    '请输入平均因子 ',
    '中频区信号平均强度',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cycles_01_1hz',
    '循环次数 (0.1-1Hz)',
    'Cycles',
    'int',
    '0.1-1 Hz',
    0,
    'input',
    'range',
    1,
    25,
    1,
    '请输入循环次数 ',
    '该频段每频率点测量周期数',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cycles_01_1',
    '循环次数 (0.01-0.1Hz)',
    'Cycles',
    'int',
    '0.01-0.1',
    0,
    'input',
    'range',
    1,
    25,
    1,
    '请输入循环次数 ',
    '该频段每频率点测量周期数',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cycles_1e3_1e2',
    '循环次数 (0.001-0.01Hz)',
    'Cycles',
    'int',
    '1e-3-1e-2',
    0,
    'input',
    'range',
    1,
    25,
    1,
    '请输入循环次数 ',
    '该频段每频率点测量周期数',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cycles_1e4_1e3',
    '循环次数 (0.0001-0.001Hz)',
    'Cycles',
    'int',
    '1e-4-1e-3',
    0,
    'input',
    'range',
    1,
    16,
    1,
    '请输入循环次数 ',
    '该频段每频率点测量周期数',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cycles_1e5_1e4',
    '循环次数 (0.00001-0.0001Hz)',
    'Cycles',
    'int',
    '1e-5-1e-4',
    0,
    'input',
    'range',
    1,
    4,
    1,
    '请输入循环次数 ',
    '该频段每频率点测量周期数',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'points',
    '每十倍频点数',
    'Points',
    'int',
    'all freqs',
    0,
    'input',
    'range',
    0,
    100,
    1,
    '请输入每十倍频点数',
    '频率分布密度',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'bias_dc_current',
    '直流偏置电流',
    'Bias DC Current',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入直流偏置电流',
    '运行时施加直流补偿',
    'IMP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '测试基准电压' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'high_freq' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.0001 AS method_min, 2000000 AS method_max, 19999.999999 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-4 - 2e6' AS doc_range_raw, '频率扫描最高值（2MHz）' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'low_freq' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1e-05 AS method_min, 100000 AS method_max, 1000 AS method_step, '1e-05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-5 - 1e5' AS doc_range_raw, '频率扫描最低值（0.00001Hz）' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'amplitude' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1e-05 AS method_min, 0.7 AS method_max, 0.01 AS method_step, '1e-05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-5 - 0.7' AS doc_range_raw, '扰动信号幅值' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '激励开始前电极稳定时间' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'sensitivity_scale' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '自动/手动' AS doc_range_raw, '灵敏度档位控制方式' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'meas_mode' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, 'FT/单频/恒电流' AS doc_range_raw, '>100Hz频段的测量技术选择' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'avrg_high' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.1 AS method_min, 4 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '1K-1M Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.1 - 4' AS doc_range_raw, '高频区信号平均强度' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'avrg_low' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 256 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '1-999 Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 256' AS doc_range_raw, '中频区信号平均强度' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'cycles_01_1hz' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 25 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '0.1-1 Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-25' AS doc_range_raw, '该频段每频率点测量周期数' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'cycles_01_1' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 110 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 25 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '0.01-0.1' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-25' AS doc_range_raw, '该频段每频率点测量周期数' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'cycles_1e3_1e2' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 120 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 25 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '1e-3-1e-2' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-25' AS doc_range_raw, '该频段每频率点测量周期数' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'cycles_1e4_1e3' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 130 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 16 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '1e-4-1e-3' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-16' AS doc_range_raw, '该频段每频率点测量周期数' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'cycles_1e5_1e4' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 140 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 4 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '1e-5-1e-4' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1-4' AS doc_range_raw, '该频段每频率点测量周期数' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'points' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 150 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'all freqs' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100' AS doc_range_raw, '频率分布密度' AS doc_desc_raw, 'IMP参数' AS remark
    UNION ALL
    SELECT 'bias_dc_current' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 160 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '关/量程控制/开' AS doc_range_raw, '运行时施加直流补偿' AS doc_desc_raw, 'IMP参数' AS remark
) cfg
WHERE m.method_code = 'IMP'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在频率高于 100 Hz 时，会同时测量电流和电位以计算阻抗。每个十倍频程内将测量 12 个频率分量。在采用傅里叶变换的情况下，每次测量涵盖一个十倍频程的频率范围。在频率低于 100 Hz 时，仅测量电流，假设施加的电位无额外相位偏移且准确。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在频率高于 100 Hz 时，会同时测量电流和电位以计算阻抗。每个十倍频程内将测量 12 个频率分量。在采用傅里叶变换的情况下，每次测量涵盖一个十倍频程的频率范围。在频率低于 100 Hz 时，仅测量电流，假设施加的电位无额外相位偏移且准确。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当直流（DC）电流较大而交流（AC）电流较小时，由于直流电流可能导致溢出，因此无法提高灵敏度。在频率相对较低时，这一问题更为严重。施加直流电流偏置可允许更高的交流信号放大。为此目的，采用了一个 16 位数模转换器（DAC）。另一方面，如果预期直流电流不大且频率较高，可能无需施加直流电流偏置。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当直流（DC）电流较大而交流（AC）电流较小时，由于直流电流可能导致溢出，因此无法提高灵敏度。在频率相对较低时，这一问题更为严重。施加直流电流偏置可允许更高的交流信号放大。为此目的，采用了一个 16 位数模转换器（DAC）。另一方面，如果预期直流电流不大且频率较高，可能无需施加直流电流偏置。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '电源线频率（根据所在地区不同，为 50 Hz 或 60 Hz）可能会干扰测量。在 1-100 Hz 频率范围内，通过延长测量时间可提高该频率范围的数据质量。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '电源线频率（根据所在地区不同，为 50 Hz 或 60 Hz）可能会干扰测量。在 1-100 Hz 频率范围内，通过延长测量时间可提高该频率范围的数据质量。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '默认情况下，使用自动灵敏度量程。也可通过点击“手动”按钮以打开“手动灵敏度设置”对话框，从而手动覆盖灵敏度量程设置。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '默认情况下，使用自动灵敏度量程。也可通过点击“手动”按钮以打开“手动灵敏度设置”对话框，从而手动覆盖灵敏度量程设置。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'imp_freq_range_order',
    '阻抗频率范围顺序校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{">": [{"var": "high_freq"}, {"var": "low_freq"}]}',
    '高频上限必须大于低频下限',
    NULL,
    'block',
    NULL,
    'error',
    '高频上限必须大于低频下限',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'imp_freq_range_order'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'imp_freq_range_order' AS rule_code, 'high_freq' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'imp_freq_range_order' AS rule_code, 'low_freq' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'IMP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：交流阻抗-时间分析（IMPT）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    IMPT 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '基准直流电位',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'amplitude',
    '交流幅值 (V)',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.0001,
    1.5,
    0.1,
    '请输入交流幅值 ',
    '叠加交流信号振幅',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'frequency',
    '频率 (Hz)',
    'Frequency',
    'decimal',
    'Hz',
    6,
    'input',
    'range',
    0.0001,
    1000000,
    9999.999999,
    '请输入频率 ',
    '交流信号频率',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_interval',
    '采样间隔 (s)',
    'Sample Interval',
    'decimal',
    's',
    6,
    'input',
    'range',
    1,
    20000,
    199.99,
    '请输入采样间隔 ',
    '阻抗数据采集间隔',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'run_time',
    '总时长 (s)',
    'Run Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    1,
    500000,
    4999.99,
    '请输入总时长 ',
    '实验累计持续时间',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cycles',
    '低频循环次数 (<10Hz)',
    'Cycles',
    'int',
    '< 10 Hz',
    0,
    'input',
    'range',
    1,
    100,
    1,
    '请输入低频循环次数 ',
    '单频点测量重复次数',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '数据采集前稳定时间',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'bias_dc_current',
    '直流偏置电流',
    'Bias DC Current',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入直流偏置电流',
    '实验期间施加直流极化电流',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity_scale',
    '灵敏度量程',
    'Sensitivity Scale',
    'decimal',
    NULL,
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度量程',
    '电流检测量程（自动/手动）',
    'IMPT参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '基准直流电位' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'amplitude' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 1.5 AS method_max, 0.1 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 1.5' AS doc_range_raw, '叠加交流信号振幅' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'frequency' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 1000000 AS method_max, 9999.999999 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 1000000' AS doc_range_raw, '交流信号频率' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'sample_interval' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1 AS method_min, 20000 AS method_max, 199.99 AS method_step, '1.0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 20000' AS doc_range_raw, '阻抗数据采集间隔' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'run_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 500000 AS method_max, 4999.99 AS method_step, '1.0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 500000' AS doc_range_raw, '实验累计持续时间' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 100 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '< 10 Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 100' AS doc_range_raw, '单频点测量重复次数' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '数据采集前稳定时间' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'bias_dc_current' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '关闭/量程/开启' AS doc_range_raw, '实验期间施加直流极化电流' AS doc_desc_raw, 'IMPT参数' AS remark
    UNION ALL
    SELECT 'sensitivity_scale' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测量程（自动/手动）' AS doc_desc_raw, 'IMPT参数' AS remark
) cfg
WHERE m.method_code = 'IMPT'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '若采样间隔小于实际采样所需时间，系统将自动对其进行调整。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '若采样间隔小于实际采样所需时间，系统将自动对其进行调整。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '增加循环次数有助于提升信噪比，但同时也会延长实验的运行时间。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '增加循环次数有助于提升信噪比，但同时也会延长实验的运行时间。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当直流（DC）电流较大而交流（AC）电流较小时，由于直流电流可能导致溢出，因此无法提高灵敏度。在频率相对较低的情况下，这一问题更为严重。施加直流电流偏置可允许更高的交流信号放大。为此目的，采用了一个 16 位数模转换器（DAC）。另一方面，如果预期直流电流不大且频率较高，可能无需施加直流电流偏置。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当直流（DC）电流较大而交流（AC）电流较小时，由于直流电流可能导致溢出，因此无法提高灵敏度。在频率相对较低的情况下，这一问题更为严重。施加直流电流偏置可允许更高的交流信号放大。为此目的，采用了一个 16 位数模转换器（DAC）。另一方面，如果预期直流电流不大且频率较高，可能无需施加直流电流偏置。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '默认情况下，系统使用自动灵敏度量程。在实验过程中，系统会测试电流大小并确定合适的灵敏度量程。通常情况下，这一设置效果良好。不过，在某些情况下，手动覆盖灵敏度量程设置可能会获得更好的结果。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '默认情况下，系统使用自动灵敏度量程。在实验过程中，系统会测试电流大小并确定合适的灵敏度量程。通常情况下，这一设置效果良好。不过，在某些情况下，手动覆盖灵敏度量程设置可能会获得更好的结果。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'impt_sample_interval_auto_adjust_warn',
    '采样间隔自动调整提示',
    'warn',
    'on_submit',
    'jsonlogic',
    '{"<": [{"var": "sample_interval"}, 0.001]}',
    NULL,
    '采样间隔小于测量所需时间时将自动调整',
    'warn',
    NULL,
    'warn',
    '采样间隔小于测量所需时间时将自动调整',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'impt_sample_interval_auto_adjust_warn'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'impt_sample_interval_auto_adjust_warn' AS rule_code, 'sample_interval' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'IMPT'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：交流阻抗-电位测量（IMPE）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    IMPE 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_e',
    '初始电位 (V)',
    'Init E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入初始电位 ',
    '扫描起始直流电位',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_e',
    '终止电位 (V)',
    'Final E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入终止电位 ',
    '扫描终点直流电位',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'incr_e',
    '电位增量 (V)',
    'Incr E',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    0.25,
    0.01,
    '请输入电位增量 ',
    '阶梯扫描步长',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'amplitude',
    '交流幅值 (V)',
    'Amplitude',
    'decimal',
    'V',
    6,
    'input',
    'range',
    0.001,
    1.5,
    0.1,
    '请输入交流幅值 ',
    '叠加交流扰动信号振幅',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'frequency',
    '频率 (Hz)',
    'Frequency',
    'decimal',
    'Hz',
    6,
    'input',
    'range',
    0.0001,
    100000,
    999.999999,
    '请输入频率 ',
    '交流信号频率范围',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cycles',
    '低频循环次数 (<10Hz)',
    'Cycles',
    'int',
    '< 10 Hz',
    0,
    'input',
    'range',
    1,
    100,
    1,
    '请输入低频循环次数 ',
    '单频点测量重复次数',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '数据采集前电极稳定时间',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'bias_dc_current',
    '直流偏置电流',
    'Bias DC Current',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入直流偏置电流',
    '实验期间直流极化控制',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity_scale',
    '灵敏度量程',
    'Sensitivity Scale',
    'decimal',
    NULL,
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入灵敏度量程',
    '电流检测档位（自动/手动）',
    'IMPE参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描起始直流电位' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'final_e' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10~10' AS doc_range_raw, '扫描终点直流电位' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'incr_e' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 0.25 AS method_max, 0.01 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 0.25' AS doc_range_raw, '阶梯扫描步长' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'amplitude' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.001 AS method_min, 1.5 AS method_max, 0.1 AS method_step, '0.001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.001 - 1.5' AS doc_range_raw, '叠加交流扰动信号振幅' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'frequency' AS param_code, 'pulse' AS group_code, '脉冲参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.0001 AS method_min, 100000 AS method_max, 999.999999 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 - 100000' AS doc_range_raw, '交流信号频率范围' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 100 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, '< 10 Hz' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 - 100' AS doc_range_raw, '单频点测量重复次数' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '数据采集前电极稳定时间' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'bias_dc_current' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '关闭/量程/开启' AS doc_range_raw, '实验期间直流极化控制' AS doc_desc_raw, 'IMPE参数' AS remark
    UNION ALL
    SELECT 'sensitivity_scale' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-12 - 0.1' AS doc_range_raw, '电流检测档位（自动/手动）' AS doc_desc_raw, 'IMPE参数' AS remark
) cfg
WHERE m.method_code = 'IMPE'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '当直流（DC）电流较大而交流（AC）电流较小时，由于直流电流可能会超出测量设备的动态范围，导致灵敏度无法进一步提高，因为直流电流过载会干扰测量。在频率相对较低的情况下，这一问题更为严重，因为低频时直流电流对总电流的影响更为显著。为了解决这一问题，可以通过施加直流电流偏置来允许更高的交流信号放大。这样，交流信号可以在一个更高的直流基线上进行测量，从而避免直流电流过载。为此目的，系统中使用了一个16位数模转换器（DAC）。另一方面，如果预期直流电流不会很大，并且频率较高，那么施加直流电流偏置可能就不是必要的。因为在高频率下，交流电流分量相对较大，直流电流对总电流的影响较小，不太可能导致过载。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '当直流（DC）电流较大而交流（AC）电流较小时，由于直流电流可能会超出测量设备的动态范围，导致灵敏度无法进一步提高，因为直流电流过载会干扰测量。在频率相对较低的情况下，这一问题更为严重，因为低频时直流电流对总电流的影响更为显著。为了解决这一问题，可以通过施加直流电流偏置来允许更高的交流信号放大。这样，交流信号可以在一个更高的直流基线上进行测量，从而避免直流电流过载。为此目的，系统中使用了一个16位数模转换器（DAC）。另一方面，如果预期直流电流不会很大，并且频率较高，那么施加直流电流偏置可能就不是必要的。因为在高频率下，交流电流分量相对较大，直流电流对总电流的影响较小，不太可能导致过载。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '默认情况下，系统使用自动灵敏度量程。在实验过程中，系统会自动测试电流大小，并根据测试结果确定合适的灵敏度量程。这一自动设置通常能够很好地工作，满足大多数实验需求。但在某些特殊情况下，手动覆盖灵敏度量程设置可能会获得更好的结果。例如，当实验条件非常特殊，或者对测量精度有极高要求时，手动设置灵敏度量程可能更为合适。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '默认情况下，系统使用自动灵敏度量程。在实验过程中，系统会自动测试电流大小，并根据测试结果确定合适的灵敏度量程。这一自动设置通常能够很好地工作，满足大多数实验需求。但在某些特殊情况下，手动覆盖灵敏度量程设置可能会获得更好的结果。例如，当实验条件非常特殊，或者对测量精度有极高要求时，手动设置灵敏度量程可能更为合适。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'impe_init_final_diff_min',
    '初始终止电位差最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '初始电位与终止电位差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'IMPE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'impe_init_final_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'impe_init_final_diff_min' AS rule_code, 'init_e' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'impe_init_final_diff_min' AS rule_code, 'final_e' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'IMPE'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：计时电位法（CP）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    CP 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cathodic_current',
    '阴极电流 (A)',
    'Cathodic Curr.',
    'decimal',
    'A',
    6,
    'input',
    'range',
    -2,
    2,
    1e-12,
    '请输入阴极电流 ',
    '受控阴极电流值',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'anodic_current',
    '阳极电流 (A)',
    'Anodic Current',
    'decimal',
    'A',
    6,
    'input',
    'range',
    -2,
    2,
    1e-12,
    '请输入阳极电流 ',
    '受控阳极电流值',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'high_e_limit',
    '电位上限 (V)',
    'High E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位上限 ',
    '高电位限制值',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'high_e_hold_t',
    '高电位保持时间 (s)',
    'High E Hold T.',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入高电位保持时间 ',
    '高电位维持时长',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'low_e_limit',
    '电位下限 (V)',
    'Low E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位下限 ',
    '低电位限制值',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'low_e_hold_t',
    '低电位保持时间 (s)',
    'Low E Hold T.',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入低电位保持时间 ',
    '低电位维持时长',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'cathodic_time',
    '阴极运行时间 (s)',
    'Cathodic Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.005,
    100000,
    999.99995,
    '请输入阴极运行时间 ',
    '阴极极化持续时间',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'anodic_time',
    '阳极运行时间 (s)',
    'Anodic Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.005,
    100000,
    999.99995,
    '请输入阳极运行时间 ',
    '阳极极化持续时间',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'initial_polarity',
    '初始极性',
    'Initial Polarity',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入初始极性',
    '首段极化方向选择',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'data_stor_intvl',
    '数据存储间隔 (s)',
    'Data Stor. Intvl',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    500,
    4.999999,
    '请输入数据存储间隔 ',
    '数据记录时间间隔',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'num_of_segments',
    '循环段数',
    'Num. of Segments',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    1000000,
    1,
    '请输入循环段数',
    '半周期循环次数',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'curr_switch_prior',
    '电流切换模式',
    'Curr. Switch. Prior.',
    'enum',
    NULL,
    6,
    'select',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入电流切换模式',
    '极性切换控制条件',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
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
    '请输入辅助信号记录',
    '采样间隔≥0.0005s时同步记录外部信号',
    'CP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'cathodic_current' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -2 AS method_min, 2 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-2 ~ +2' AS doc_range_raw, '受控阴极电流值' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'anodic_current' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -2 AS method_min, 2 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-2 ~ +2' AS doc_range_raw, '受控阳极电流值' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'high_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '高电位限制值' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'high_e_hold_t' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 ~ 100000' AS doc_range_raw, '高电位维持时长' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'low_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '低电位限制值' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'low_e_hold_t' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 ~ 100000' AS doc_range_raw, '低电位维持时长' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'cathodic_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.005 AS method_min, 100000 AS method_max, 999.99995 AS method_step, '0.005' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.005 ~ 100000' AS doc_range_raw, '阴极极化持续时间' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'anodic_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 80 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.005 AS method_min, 100000 AS method_max, 999.99995 AS method_step, '0.005' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.005 ~ 100000' AS doc_range_raw, '阳极极化持续时间' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'initial_polarity' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 90 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '阴极/阳极' AS doc_range_raw, '首段极化方向选择' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'data_stor_intvl' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 100 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.0001 AS method_min, 500 AS method_max, 4.999999 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 ~ 500' AS doc_range_raw, '数据记录时间间隔' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'num_of_segments' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 110 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1 AS method_min, 1000000 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 ~ 1000000' AS doc_range_raw, '半周期循环次数' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'curr_switch_prior' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 120 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '' AS default_value_text, 'select' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '电位/时间' AS doc_range_raw, '极性切换控制条件' AS doc_desc_raw, 'CP参数' AS remark
    UNION ALL
    SELECT 'aux_signal_rec' AS param_code, 'advanced_logic' AS group_code, '高级逻辑' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 130 AS display_order, 0 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'switch' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '勾选/取消' AS doc_range_raw, '采样间隔≥0.0005s时同步记录外部信号' AS doc_desc_raw, 'CP参数' AS remark
) cfg
WHERE m.method_code = 'CP'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CP'
  AND pd.param_code IN ('aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = 'CP'
  AND pd.param_code IN ('aux_signal_rec')
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );

-- enum options for curr_switch_prior
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, cfg.option_value, cfg.option_label, cfg.option_order, cfg.is_default, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
JOIN (
    SELECT '电位' AS option_value, '电位' AS option_label, 10 AS option_order, 1 AS is_default
    UNION ALL
    SELECT '时间' AS option_value, '时间' AS option_label, 20 AS option_order, 0 AS is_default
) cfg
WHERE m.method_code = 'CP' AND pd.param_code = 'curr_switch_prior'
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o
      WHERE o.method_param_id = mp.id AND o.option_value = cfg.option_value
  );

-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '阴极电流与阳极电流分别对应还原反应和氧化反应。在还原反应过程中，当达到设定的低电位（Low E）极限时，电流极性会自动切换为阳极极性。类似地，在氧化反应过程中，当达到设定的高电位（High E）极限时，电流极性会自动切换为阴极极性。当电流极性切换次数（即分段数，Segments）达到预设值时，实验将停止。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '阴极电流与阳极电流分别对应还原反应和氧化反应。在还原反应过程中，当达到设定的低电位（Low E）极限时，电流极性会自动切换为阳极极性。类似地，在氧化反应过程中，当达到设定的高电位（High E）极限时，电流极性会自动切换为阴极极性。当电流极性切换次数（即分段数，Segments）达到预设值时，实验将停止。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '“初始极性”（Initial Polarity）参数用于指定实验开始时的电流极性。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '“初始极性”（Initial Polarity）参数用于指定实验开始时的电流极性。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，数据更新和存储的速率将保持一致（即由“数据存储间隔”（Data Storage Intvl）参数决定）。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，数据更新和存储的速率将保持一致（即由“数据存储间隔”（Data Storage Intvl）参数决定）。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '应根据实验的持续时间来选择合适的数据采样间隔。实验时间越长，采样间隔也应相应设置得越长。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '应根据实验的持续时间来选择合适的数据采样间隔。实验时间越长，采样间隔也应相应设置得越长。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，一旦数据量超过允许的最大点数，数据存储间隔将自动加倍。因此，即使实验时间意外延长，数据点也不会发生溢出。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，一旦数据量超过允许的最大点数，数据存储间隔将自动加倍。因此，即使实验时间意外延长，数据点也不会发生溢出。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '可以指定大量的分段数（Segments），但数据仅会对前400个分段进行存储。后续的分段在实验运行过程中会显示，但不会被存储。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '可以指定大量的分段数（Segments），但数据仅会对前400个分段进行存储。后续的分段在实验运行过程中会显示，但不会被存储。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'tip', '电流极性可以在达到指定的电位或指定的时间时进行切换。阴极极性和阳极极性的切换时间可以不同。但需要注意的是，即使选择了“时间切换”（Time switching）模式，如果达到限制电位，电流极性仍会被反转，以保护电极不受损坏。', 70, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '电流极性可以在达到指定的电位或指定的时间时进行切换。阴极极性和阳极极性的切换时间可以不同。但需要注意的是，即使选择了“时间切换”（Time switching）模式，如果达到限制电位，电流极性仍会被反转，以保护电极不受损坏。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'cp_high_low_limit_diff_min',
    '电位上下限差值最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},{">=":[{"-":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},0.01]}]}',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'cp_high_low_limit_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'cp_high_low_limit_diff_min' AS rule_code, 'high_e_limit' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'cp_high_low_limit_diff_min' AS rule_code, 'low_e_limit' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'CP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：电流扫描计时电位法（CPCR）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    CPCR 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'init_current',
    '初始电流 (A)',
    'Init Current',
    'decimal',
    'A',
    6,
    'input',
    'range',
    -2,
    2,
    1e-12,
    '请输入初始电流 ',
    '起始控制电流（阴极/阳极）',
    'CPCR参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'final_current',
    '终止电流 (A)',
    'Final Current',
    'decimal',
    'A',
    6,
    'input',
    'range',
    -2,
    2,
    1e-12,
    '请输入终止电流 ',
    '结束控制电流（阴极/阳极）',
    'CPCR参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'scan_rate',
    '扫描速率 (A/s)',
    'Scan Rate',
    'decimal',
    'A/s',
    12,
    'input',
    'range',
    1e-12,
    0.1,
    1e-12,
    '请输入扫描速率 ',
    '电流变化速率',
    'CPCR参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'high_e_limit',
    '电位上限 (V)',
    'High E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位上限 ',
    '最高允许电位',
    'CPCR参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'low_e_limit',
    '电位下限 (V)',
    'Low E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位下限 ',
    '最低允许电位',
    'CPCR参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'data_stor_intvl',
    '数据存储间隔 (s)',
    'Data Stor. Intvl',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.0001,
    500,
    4.999999,
    '请输入数据存储间隔 ',
    '数据记录时间间隔',
    'CPCR参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'init_current' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -2 AS method_min, 2 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-2 ~ +2' AS doc_range_raw, '起始控制电流（阴极/阳极）' AS doc_desc_raw, 'CPCR参数' AS remark
    UNION ALL
    SELECT 'final_current' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -2 AS method_min, 2 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-2 ~ +2' AS doc_range_raw, '结束控制电流（阴极/阳极）' AS doc_desc_raw, 'CPCR参数' AS remark
    UNION ALL
    SELECT 'scan_rate' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 1e-12 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-12' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/s' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1e-12 ~ 0.1' AS doc_range_raw, '电流变化速率' AS doc_desc_raw, 'CPCR参数' AS remark
    UNION ALL
    SELECT 'high_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '最高允许电位' AS doc_desc_raw, 'CPCR参数' AS remark
    UNION ALL
    SELECT 'low_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '最低允许电位' AS doc_desc_raw, 'CPCR参数' AS remark
    UNION ALL
    SELECT 'data_stor_intvl' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0.0001 AS method_min, 500 AS method_max, 4.999999 AS method_step, '0.0001' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.0001 ~ 500' AS doc_range_raw, '数据记录时间间隔' AS doc_desc_raw, 'CPCR参数' AS remark
) cfg
WHERE m.method_code = 'CPCR'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '初始电流与最终电流之间的差值应至少为 1e-9 安培（A）。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '初始电流与最终电流之间的差值应至少为 1e-9 安培（A）。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '阴极电流和阳极电流分别对应还原反应和氧化反应。如果在还原反应过程中达到高电位（High E）或低电位（Low E）的极限，实验将停止。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '阴极电流和阳极电流分别对应还原反应和氧化反应。如果在还原反应过程中达到高电位（High E）或低电位（Low E）的极限，实验将停止。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '运行实验至少需要 10 个数据点。如需满足此要求，可根据需要降低电流扫描速率或缩短采样间隔。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '运行实验至少需要 10 个数据点。如需满足此要求，可根据需要降低电流扫描速率或缩短采样间隔。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，数据更新和存储的速率将保持一致（即由“数据存储间隔”（Data Storage Intvl）参数决定）。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，数据更新和存储的速率将保持一致（即由“数据存储间隔”（Data Storage Intvl）参数决定）。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'warning', '应根据实验的持续时间来选择合适的数据采样间隔。实验时间越长，采样间隔也应相应设置得越长。', 50, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '应根据实验的持续时间来选择合适的数据采样间隔。实验时间越长，采样间隔也应相应设置得越长。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '在实验过程中，一旦数据量超过允许的最大点数，数据存储间隔将自动加倍。因此，即使实验时间意外延长，数据点也不会发生溢出。', 60, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '在实验过程中，一旦数据量超过允许的最大点数，数据存储间隔将自动加倍。因此，即使实验时间意外延长，数据点也不会发生溢出。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'cpcr_high_low_limit_diff_min',
    '电位上下限差值最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},{">=":[{"-":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},0.01]}]}',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'cpcr_high_low_limit_diff_min'
  );
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'cpcr_init_final_current_diff_min',
    '初始终止电流差值最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"or":[{">=":[{"-":[{"var":"final_current"},{"var":"init_current"}]},1e-9]},{">=":[{"-":[{"var":"init_current"},{"var":"final_current"}]},1e-9]}]}',
    '初始电流与终止电流差值必须大于等于 1e-9 A',
    NULL,
    'block',
    NULL,
    'error',
    '初始电流与终止电流差值必须大于等于 1e-9 A',
    20,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'cpcr_init_final_current_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'cpcr_high_low_limit_diff_min' AS rule_code, 'high_e_limit' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'cpcr_high_low_limit_diff_min' AS rule_code, 'low_e_limit' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'cpcr_init_final_current_diff_min' AS rule_code, 'init_current' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'cpcr_init_final_current_diff_min' AS rule_code, 'final_current' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'CPCR'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：多电流阶跃法（ISTEP）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    ISTEP 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_seq_1_12',
    '步骤序列1-12',
    'Step Seq. 1-12',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入步骤序列1-12',
    '',
    'ISTEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_i',
    '步骤电流i (A)',
    'Step i',
    'decimal',
    'A',
    6,
    'input',
    'range',
    -2,
    2,
    1e-12,
    '请输入步骤电流i ',
    '第i步施加的电流（阴极/阳极）',
    'ISTEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'step_time',
    '步骤时间 (s)',
    'Step Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    10000,
    1e-12,
    '请输入步骤时间 ',
    '第i步持续时间',
    'ISTEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'high_e_limit',
    '电位上限 (V)',
    'High E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位上限 ',
    '电压保护上限',
    'ISTEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'low_e_limit',
    '电位下限 (V)',
    'Low E Limit',
    'decimal',
    'V',
    6,
    'input',
    'range',
    -10,
    10,
    1e-12,
    '请输入电位下限 ',
    '电压保护下限',
    'ISTEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'no_of_cycles',
    '循环次数',
    'No. of Cycles',
    'int',
    NULL,
    0,
    'input',
    'range',
    1,
    10000,
    1,
    '请输入循环次数',
    '序列重复次数',
    'ISTEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'smpl_intv',
    '采样间隔 (s)',
    'Smpl Intv',
    'decimal',
    's',
    6,
    'input',
    'range',
    1e-05,
    1,
    0.01,
    '请输入采样间隔 ',
    '数据采集时间分辨率',
    'ISTEP参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'step_seq_1_12' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '' AS doc_range_raw, '步骤序列1-12' AS doc_desc_raw, 'ISTEP参数' AS remark
    UNION ALL
    SELECT 'step_i' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -2 AS method_min, 2 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-2 ~ +2' AS doc_range_raw, '第i步施加的电流（阴极/阳极）' AS doc_desc_raw, 'ISTEP参数' AS remark
    UNION ALL
    SELECT 'step_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 10000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 ~ 10000' AS doc_range_raw, '第i步持续时间' AS doc_desc_raw, 'ISTEP参数' AS remark
    UNION ALL
    SELECT 'high_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '电压保护上限' AS doc_desc_raw, 'ISTEP参数' AS remark
    UNION ALL
    SELECT 'low_e_limit' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, -10 AS method_min, 10 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '-10 ~ +10' AS doc_range_raw, '电压保护下限' AS doc_desc_raw, 'ISTEP参数' AS remark
    UNION ALL
    SELECT 'no_of_cycles' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1 AS method_min, 10000 AS method_max, 1 AS method_step, '1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1 ~ 10000' AS doc_range_raw, '序列重复次数' AS doc_desc_raw, 'ISTEP参数' AS remark
    UNION ALL
    SELECT 'smpl_intv' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 70 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 1e-05 AS method_min, 1 AS method_max, 0.01 AS method_step, '1e-05' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.00001 ~ 1' AS doc_range_raw, '数据采集时间分辨率' AS doc_desc_raw, 'ISTEP参数' AS remark
) cfg
WHERE m.method_code = 'ISTEP'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );




-- -----------------------------
-- 3. 技术说明表
-- -----------------------------
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '持续时间过短的步骤将被忽略：任何持续时间小于 0.001 秒或短于采样间隔的步骤都将被系统忽略，不进行任何处理或记录。', 10, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ISTEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '持续时间过短的步骤将被忽略：任何持续时间小于 0.001 秒或短于采样间隔的步骤都将被系统忽略，不进行任何处理或记录。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '采样间隔较长时的实时数据传输与显示：如果采样间隔超过 0.002 秒，数据将在实验过程中实时传输并显示，便于用户即时监控实验进展。', 20, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ISTEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '采样间隔较长时的实时数据传输与显示：如果采样间隔超过 0.002 秒，数据将在实验过程中实时传输并显示，便于用户即时监控实验进展。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '电位达到极限时的实验停止：当电位达到预设的高电位极限（High E Limit）或低电位极限（Low E Limit）时，实验将自动停止，以防止设备损坏或数据不准确。', 30, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ISTEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '电位达到极限时的实验停止：当电位达到预设的高电位极限（High E Limit）或低电位极限（Low E Limit）时，实验将自动停止，以防止设备损坏或数据不准确。'
  );
INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, 'note', '实验后数据传输时的采样间隔自动调整：若实验结束后需要传输数据，且（步骤时间 * 循环次数 / 采样间隔）的计算结果超过 128K，采样间隔将自动增加。这一调整旨在确保数据传输的效率和准确性，避免因数据量过大而导致的传输问题。', 40, 'system', 'system', 0
FROM ec_method
WHERE method_code = 'ISTEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = '实验后数据传输时的采样间隔自动调整：若实验结束后需要传输数据，且（步骤时间 * 循环次数 / 采样间隔）的计算结果超过 128K，采样间隔将自动增加。这一调整旨在确保数据传输的效率和准确性，避免因数据量过大而导致的传输问题。'
  );

-- -----------------------------
-- 4. 方法规则表
-- -----------------------------
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'istep_step_time_min_warn',
    '阶跃时间下限提示',
    'warn',
    'on_change',
    'jsonlogic',
    '{"<": [{"var": "step_time"}, 0.001]}',
    NULL,
    '阶跃时间小于 0.001 秒时该步将被忽略',
    'warn',
    NULL,
    'warn',
    '阶跃时间小于 0.001 秒时该步将被忽略',
    10,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'ISTEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'istep_step_time_min_warn'
  );
INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    'istep_high_low_limit_diff_min',
    '电位上下限差值最小校验',
    'validate',
    'on_submit',
    'jsonlogic',
    '{"and":[{">=":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},{">=":[{"-":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},0.01]}]}',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    NULL,
    'block',
    NULL,
    'error',
    '电位上限与电位下限差值必须大于等于 0.01 V',
    20,
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = 'ISTEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = 'istep_high_low_limit_diff_min'
  );

-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
    SELECT 'istep_step_time_min_warn' AS rule_code, 'step_time' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'istep_high_low_limit_diff_min' AS rule_code, 'high_e_limit' AS param_code, 'input' AS param_role
    UNION ALL
    SELECT 'istep_high_low_limit_diff_min' AS rule_code, 'low_e_limit' AS param_code, 'input' AS param_role
) v ON r.rule_code = v.rule_code
WHERE m.method_code = 'ISTEP'
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );

-- =========================================================
-- 初始化：电化学噪声测量（ECN）
-- =========================================================

-- -----------------------------
-- 1. 参数字典表
--    ECN 参数定义
-- -----------------------------
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sample_interval',
    '采样间隔 (s)',
    'Sample Interval',
    'decimal',
    's',
    6,
    'input',
    'range',
    0.1,
    10,
    0.1,
    '请输入采样间隔 ',
    '数据采集时间间隔',
    'ECN参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'run_time',
    '运行时间 (s)',
    'Run Time',
    'decimal',
    's',
    6,
    'input',
    'range',
    10,
    100000,
    999.9,
    '请输入运行时间 ',
    '实验总持续时间',
    'ECN参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'quiet_time',
    '静置时间 (s)',
    'Quiet Time',
    'decimal',
    's',
    12,
    'input',
    'range',
    0,
    100000,
    1e-12,
    '请输入静置时间 ',
    '实验开始前稳定时间',
    'ECN参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'sensitivity',
    '灵敏度 (A/V)',
    'Sensitivity',
    'decimal',
    'A/V',
    12,
    'input',
    'range',
    1e-09,
    0.1,
    1e-12,
    '请输入灵敏度 ',
    '电流检测量程',
    'ECN参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'potential_gain',
    '电位增益',
    'Potential Gain',
    'string',
    NULL,
    6,
    'input',
    'free',
    NULL,
    NULL,
    NULL,
    '请输入电位增益',
    '电位噪声测量增益档位',
    'ECN参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;
INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    'meas_mode',
    '测量模式',
    'Meas. Mode',
    'enum',
    NULL,
    6,
    'select',
    'enum',
    NULL,
    NULL,
    NULL,
    '请输入测量模式',
    '信号采集模式选择',
    'ECN参数',
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;

-- -----------------------------
-- 2. 方法参数配置表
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
    SELECT 'sample_interval' AS param_code, 'scan' AS group_code, '扫描参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 10 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 0 AS is_common, 0.1 AS method_min, 10 AS method_max, 0.1 AS method_step, '0.1' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0.1 - 10' AS doc_range_raw, '数据采集时间间隔' AS doc_desc_raw, 'ECN参数' AS remark
    UNION ALL
    SELECT 'run_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 20 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 10 AS method_min, 100000 AS method_max, 999.9 AS method_step, '10.0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '10 - 100000' AS doc_range_raw, '实验总持续时间' AS doc_desc_raw, 'ECN参数' AS remark
    UNION ALL
    SELECT 'quiet_time' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 30 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, 0 AS method_min, 100000 AS method_max, 1e-12 AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 's' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '0 - 100000' AS doc_range_raw, '实验开始前稳定时间' AS doc_desc_raw, 'ECN参数' AS remark
    UNION ALL
    SELECT 'sensitivity' AS param_code, 'sensitivity' AS group_code, '量程参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 40 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 1 AS is_advanced, 0 AS is_common, 1e-09 AS method_min, 0.1 AS method_max, 1e-12 AS method_step, '1e-09' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, 'A/V' AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, '{"field":"auto_sens","op":"==","value":"0"}' AS enable_condition, '1e-9 - 0.1' AS doc_range_raw, '电流检测量程' AS doc_desc_raw, 'ECN参数' AS remark
    UNION ALL
    SELECT 'potential_gain' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 50 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '0' AS default_value_text, 'input' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '1, 10, 100, 1000' AS doc_range_raw, '电位噪声测量增益档位' AS doc_desc_raw, 'ECN参数' AS remark
    UNION ALL
    SELECT 'meas_mode' AS param_code, 'base' AS group_code, '基础参数' AS group_name, 'basic' AS tab_code, '基础设置' AS tab_name, 60 AS display_order, 1 AS is_required, 1 AS is_visible, 1 AS is_editable, 0 AS is_advanced, 1 AS is_common, NULL AS method_min, NULL AS method_max, NULL AS method_step, '' AS default_value_text, 'select' AS ui_component, 'half' AS ui_width, NULL AS suffix_text, NULL AS prefix_text, NULL AS validate_regex, NULL AS validate_message, NULL AS visible_condition, NULL AS enable_condition, '电流(i)/电位(E)/双参数' AS doc_range_raw, '信号采集模式选择' AS doc_desc_raw, 'ECN参数' AS remark
) cfg
WHERE m.method_code = 'ECN'
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );


-- enum options for meas_mode
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, cfg.option_value, cfg.option_label, cfg.option_order, cfg.is_default, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
JOIN (
    SELECT '电流(i)' AS option_value, '电流(i)' AS option_label, 10 AS option_order, 1 AS is_default
    UNION ALL
    SELECT '电位(E)' AS option_value, '电位(E)' AS option_label, 20 AS option_order, 0 AS is_default
    UNION ALL
    SELECT '双参数' AS option_value, '双参数' AS option_label, 30 AS option_order, 0 AS is_default
) cfg
WHERE m.method_code = 'ECN' AND pd.param_code = 'meas_mode'
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o
      WHERE o.method_param_id = mp.id AND o.option_value = cfg.option_value
  );




-- =========================================================
-- 同步全部 31 个系统方法 param_count（列表卡片展示用）
-- =========================================================
UPDATE ec_method
SET param_count = (
    SELECT COUNT(*)
    FROM ec_method_param mp
    WHERE mp.method_id = ec_method.id AND mp.is_deleted = 0
),
modifier = 'system'
WHERE method_type = 'system';
