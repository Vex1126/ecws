-- =========================================================
-- 方法库目录种子：分类 + 31 个系统内置方法
-- 数据来源：doc/电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx
-- 对齐 UI：src/modules/method_library/qml/MainView.qml
-- 执行顺序：tables.ddl.sql -> init_method_catalog.sql -> init_dml_cv.sql -> init.dml.sql -> init_dml_remaining_25.sql
-- =========================================================


-- =========================================================
-- 1. 方法分类（MainView categories，不含「全部分类」）
-- =========================================================
INSERT INTO ec_method_category (
    category_code, category_name_cn, sort_no, status, creator, modifier, is_deleted
) VALUES
('voltammetry',  '伏安法', 10, 1, 'system', 'system', 0),
('step',         '阶跃法', 20, 1, 'system', 'system', 0),
('chrono',       '计时法', 30, 1, 'system', 'system', 0),
('pulse',        '脉冲法', 40, 1, 'system', 'system', 0),
('coulometry',   '库仑法', 50, 1, 'system', 'system', 0),
('ac',           '交流法', 60, 1, 'system', 'system', 0),
('impedance',    '阻抗法', 70, 1, 'system', 'system', 0),
('noise',        '噪声法', 80, 1, 'system', 'system', 0),
('custom',       '自定义', 90, 1, 'system', 'system', 0);


-- =========================================================
-- 2. 31 个系统内置方法（SYS-001 ~ SYS-031）
-- =========================================================
INSERT INTO ec_method (
    method_uid, method_code, method_name_cn, method_name_en,
    method_type, category_code, category_name,
    icon, description, param_count, sort_no,
    status, version_no, source_doc,
    creator, modifier, is_deleted
) VALUES
-- 伏安法
('SYS-001', 'CV',    '循环伏安法',           'Cyclic Voltammetry',
 'system', 'voltammetry', '伏安法', 'activity',  '循环伏安扫描测试，用于研究电极反应机理与可逆性。', 8,  10, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-002', 'LSV',   '线性扫描伏安法',       'Linear Sweep Voltammetry',
 'system', 'voltammetry', '伏安法', 'lineChart', '线性扫描伏安测试，单向电位扫描分析法拉第电流响应。', 7,  20, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-003', 'TAFEL', 'Tafel 图',             'Tafel Plot',
 'system', 'voltammetry', '伏安法', 'lineChart', 'Tafel 极化曲线分析，用于测定交换电流密度与腐蚀速率。', 8,  30, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-004', 'PSA',   '电位溶出分析',         'Potentiometric Stripping Analysis',
 'system', 'voltammetry', '伏安法', 'lineChart', '电位溶出分析，用于痕量金属离子的定量检测。', 8,  40, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-005', 'SCV',   '阶梯波伏安法',         'Staircase Voltammetry',
 'system', 'voltammetry', '伏安法', 'activity',  '阶梯波伏安法，阶梯方式改变电位并在阶跃末端采样电流。', 9,  50, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-030', 'HMV',   '流体力学调制伏安法',   'Hydrodynamic Modulation Voltammetry',
 'system', 'voltammetry', '伏安法', 'msTune',    '流体力学调制伏安，结合对流控制研究表面反应动力学。', 10, 300, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),

-- 计时法
('SYS-006', 'CA',    '计时电流法',           'Chronoamperometry',
 'system', 'chrono', '计时法', 'zap',      '计时电流测试，恒电位下记录电流随时间变化。', 6,  60, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-007', 'CC',    '计时电量法',           'Chronocoulometry',
 'system', 'chrono', '计时法', 'zap',      '计时电量测试，积分电流得到电量随时间变化。', 6,  70, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-013', 'CP',    '计时电位法',           'Chronopotentiometry',
 'system', 'chrono', '计时法', 'zap',      '计时电位测试，恒电流下记录电位随时间变化。', 6,  130, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-014', 'CPCR',  '电流扫描计时电位法',   'Chronopotentiometry with Current Ramp',
 'system', 'chrono', '计时法', 'zap',      '电流扫描计时电位，电流线性变化下记录电位响应。', 8,  140, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-016', 'i-t',   '电流 - 时间曲线',      'Current vs. Time',
 'system', 'chrono', '计时法', 'activity',  '电流-时间曲线采集，长时间电流监测。', 5,  160, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-023', 'OCPT',  '开路电压 - 时间曲线',  'Open Circuit Potential vs. Time',
 'system', 'chrono', '计时法', 'activity',  '开路电压时间曲线，监测开路电位稳定性。', 4,  230, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),

-- 脉冲法
('SYS-008', 'DPV',   '差分脉冲伏安法',       'Differential Pulse Voltammetry',
 'system', 'pulse', '脉冲法', 'msTune',    '差分脉冲伏安，阶梯扫描叠加脉冲比较脉冲前后电流差。', 10, 80, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-009', 'NPV',   '常规脉冲伏安法',       'Normal Pulse Voltammetry',
 'system', 'pulse', '脉冲法', 'msTune',    '常规脉冲伏安，逐步变化的脉冲电位并在脉冲末端采样。', 9,  90, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-010', 'DNPV',  '差分常规脉冲伏安法',   'Differential Normal Pulse Voltammetry',
 'system', 'pulse', '脉冲法', 'msTune',    '差分常规脉冲伏安，常规脉冲基础上做差分电流检测。', 11, 100, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-011', 'SWV',   '方波伏安法',           'Square Wave Voltammetry',
 'system', 'pulse', '脉冲法', 'msTune',    '方波伏安扫描，高频方波调制采集正反向电流差。', 9,  110, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-017', 'DPA',   '差分脉冲电流检测',     'Differential Pulse Amperometry',
 'system', 'pulse', '脉冲法', 'msTune',    '差分脉冲电流检测，恒电位下脉冲调制测量电流差。', 12, 170, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-018', 'DDPA',  '双差分脉冲电流检测',   'Double Differential Pulse Amperometry',
 'system', 'pulse', '脉冲法', 'msTune',    '双差分脉冲电流检测，两级差分提升信噪比。', 13, 180, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-019', 'TPA',   '三脉冲电流检测',       'Triple Pulse Amperometry',
 'system', 'pulse', '脉冲法', 'msTune',    '三脉冲电流检测，三脉冲序列测量电流响应。', 14, 190, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-020', 'IPAD',  '积分脉冲电流检测',     'Integrated Pulse Amperometric Detection',
 'system', 'pulse', '脉冲法', 'msTune',    '积分脉冲电流检测，对脉冲电流积分提高检测灵敏度。', 13, 200, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),

-- 阶跃法
('SYS-012', 'STEP',  '多电位阶跃方法',       'Multi-Potential Step',
 'system', 'step', '阶跃法', 'zap',       '多电位阶跃，按序列施加不同电位并记录响应。', 10, 120, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-015', 'ISTEP', '多电流阶跃法',         'Multi-Current Step',
 'system', 'step', '阶跃法', 'zap',       '多电流阶跃，按序列施加不同电流并记录电位。', 10, 150, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-022', 'SSF',   '扫描 - 阶跃混合方法',  'Scan-Step Function',
 'system', 'step', '阶跃法', 'zap',       '扫描与阶跃混合方法，组合扫描与阶跃测试模式。', 9,  220, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),

-- 库仑法
('SYS-021', 'BE',    '控制电位电解库仑法',   'Bulk Electrolysis Coulometry',
 'system', 'coulometry', '库仑法', 'database', '控制电位电解库仑法，恒电位电解积分电量定量。', 8,  210, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),

-- 交流法
('SYS-024', 'ACV',   '交流（含相敏）伏安法', 'AC Voltammetry',
 'system', 'ac', '交流法', 'barChart3', '交流含相敏伏安，交流激励下测量电流幅值与相位。', 10, 240, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-025', 'SHACV', '二次谐波交流（含相敏）伏安法', 'Second Harmonic AC Voltammetry',
 'system', 'ac', '交流法', 'barChart3', '二次谐波交流伏安，利用二次谐波信号增强灵敏度。', 12, 250, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-026', 'FTACV', '傅里叶变换交流伏安法', 'Fourier Transform AC Voltammetry',
 'system', 'ac', '交流法', 'barChart3', '傅里叶变换交流伏安，频域分析交流响应。', 11, 260, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),

-- 阻抗法
('SYS-027', 'IMP',   '交流阻抗测量',         'Electrochemical Impedance Spectroscopy',
 'system', 'impedance', '阻抗法', 'barChart3', '交流阻抗谱测试，宽频域测量阻抗实部与虚部。', 10, 270, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-028', 'IMPT',  '交流阻抗 - 时间分析',  'Impedance vs. Time',
 'system', 'impedance', '阻抗法', 'barChart3', '交流阻抗时间分析，固定频率下阻抗随时间变化。', 12, 280, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),
('SYS-029', 'IMPE',  '交流阻抗 - 电位测量',  'Impedance vs. Potential',
 'system', 'impedance', '阻抗法', 'barChart3', '交流阻抗电位测量，固定频率下阻抗随电位变化。', 13, 290, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0),

-- 噪声法
('SYS-031', 'ECN',   '电化学噪声测量',       'Electrochemical Noise',
 'system', 'noise', '噪声法', 'activity',  '电化学噪声测量，分析电位与电流噪声关联。', 6,  310, 1, 1, '电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx', 'system', 'system', 0);


-- =========================================================
-- 3. 默认收藏（对齐 MethodLibraryStore 初始收藏）
-- =========================================================
INSERT INTO ec_user_method_favorite (
    user_id, method_ref, method_kind, sort_no, creator, modifier, is_deleted
) VALUES
('default', 'SYS-001', 'system', 10, 'system', 'system', 0),
('default', 'SYS-014', 'system', 20, 'system', 'system', 0),
('default', 'SYS-027', 'system', 30, 'system', 'system', 0);
