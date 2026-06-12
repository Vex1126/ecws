-- =========================================================
-- 实验序列演示种子（对齐 ExperimentSequence.tsx 初始 mock 数据）
-- 执行顺序：experiment_sequence.ddl.sql -> 本文件
-- =========================================================

INSERT INTO exp_sequence (
    sequence_uid, sequence_name, device_serial, channel_index,
    is_locked, is_running, sequence_status, parameters_json, sort_no,
    creator, modifier, is_deleted
) VALUES
(
    'seq-ch0-1',
    '电化学综合测试',
    NULL,
    0,
    0,
    0,
    'draft',
    '{"cellType":"standard","electrodeArea":1.0,"cellVolume":50,"referenceElectrode":"SCE","iRCompensation":false,"compensationLevel":85,"dataSmoothing":false,"smoothingPoints":5,"autoSave":true,"saveInterval":300}',
    10,
    'system',
    'system',
    0
),
(
    'seq-ch0-2',
    'CV-EIS组合测试',
    NULL,
    0,
    1,
    0,
    'locked',
    '{"cellType":"micro","electrodeArea":0.5,"cellVolume":10,"referenceElectrode":"Ag/AgCl","iRCompensation":true,"compensationLevel":85,"dataSmoothing":true,"smoothingPoints":5,"autoSave":true,"saveInterval":300}',
    20,
    'system',
    'system',
    0
);

INSERT INTO exp_sequence_step (
    sequence_id, step_uid, step_ns, step_type, step_name, method_ref, config_json, sort_no,
    creator, modifier, is_deleted
)
SELECT s.id, 's1', 0, 'method', '开路电压 - 时间曲线 (OCPT)', 'SYS-023', NULL, 10, 'system', 'system', 0
FROM exp_sequence s WHERE s.sequence_uid = 'seq-ch0-1';

INSERT INTO exp_sequence_step (
    sequence_id, step_uid, step_ns, step_type, step_name, method_ref, config_json, sort_no,
    creator, modifier, is_deleted
)
SELECT s.id, 's2', 1, 'method', '计时电流法 (CA)', 'SYS-006', NULL, 20, 'system', 'system', 0
FROM exp_sequence s WHERE s.sequence_uid = 'seq-ch0-1';

INSERT INTO exp_sequence_step (
    sequence_id, step_uid, step_ns, step_type, step_name, method_ref, config_json, sort_no,
    creator, modifier, is_deleted
)
SELECT s.id, 's3', 2, 'loop', 'Loop', NULL, '{"loopTo":1,"nc":9}', 30, 'system', 'system', 0
FROM exp_sequence s WHERE s.sequence_uid = 'seq-ch0-1';

INSERT INTO exp_sequence_step (
    sequence_id, step_uid, step_ns, step_type, step_name, method_ref, config_json, sort_no,
    creator, modifier, is_deleted
)
SELECT s.id, 's4', 0, 'method', '循环伏安法 (CV)', 'SYS-001', NULL, 10, 'system', 'system', 0
FROM exp_sequence s WHERE s.sequence_uid = 'seq-ch0-2';

INSERT INTO exp_sequence_step (
    sequence_id, step_uid, step_ns, step_type, step_name, method_ref, config_json, sort_no,
    creator, modifier, is_deleted
)
SELECT s.id, 's5', 1, 'wait', 'Wait', NULL, '{"waitTime":5,"waitCondition":"time"}', 20, 'system', 'system', 0
FROM exp_sequence s WHERE s.sequence_uid = 'seq-ch0-2';

INSERT INTO exp_sequence_step (
    sequence_id, step_uid, step_ns, step_type, step_name, method_ref, config_json, sort_no,
    creator, modifier, is_deleted
)
SELECT s.id, 's6', 2, 'method', '交流阻抗测量 (IMP)', 'SYS-027', NULL, 30, 'system', 'system', 0
FROM exp_sequence s WHERE s.sequence_uid = 'seq-ch0-2';

INSERT INTO exp_sequence_workspace (
    owner_user_id, active_channel_index, total_channels, available_channels, selection_json,
    modifier
) VALUES (
    'default',
    0,
    16,
    3,
    '{"0":"seq-ch0-1"}',
    'system'
);
