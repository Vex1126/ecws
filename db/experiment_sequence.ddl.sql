-- =========================================================
-- 实验序列管理（对齐 ExperimentSequence.tsx / experiments_seq 模块）
-- 与 ec_device_info.channel_index / ec_device_channel 语义对应
-- =========================================================
DROP TABLE IF EXISTS exp_sequence_step;
DROP TABLE IF EXISTS exp_sequence_workspace;
DROP TABLE IF EXISTS exp_sequence;

CREATE TABLE exp_sequence (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    sequence_uid         TEXT NOT NULL UNIQUE,
    sequence_name        TEXT NOT NULL,
    device_serial        TEXT,
    channel_index        INTEGER NOT NULL DEFAULT 0,
    is_locked            INTEGER NOT NULL DEFAULT 0 CHECK (is_locked IN (0, 1)),
    is_running           INTEGER NOT NULL DEFAULT 0 CHECK (is_running IN (0, 1)),
    sequence_status      TEXT NOT NULL DEFAULT 'draft',   -- draft/locked/running/stopped
    parameters_json      TEXT,
    sort_no              INTEGER NOT NULL DEFAULT 0,
    remark               TEXT,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT 'default',
    modifier             TEXT NOT NULL DEFAULT 'default',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1))
);

CREATE INDEX idx_exp_sequence_channel ON exp_sequence(channel_index);
CREATE INDEX idx_exp_sequence_device ON exp_sequence(device_serial);
CREATE INDEX idx_exp_sequence_status ON exp_sequence(sequence_status);
CREATE INDEX idx_exp_sequence_is_deleted ON exp_sequence(is_deleted);


CREATE TABLE exp_sequence_step (
    id                   INTEGER PRIMARY KEY AUTOINCREMENT,
    sequence_id          INTEGER NOT NULL,
    step_uid             TEXT NOT NULL,
    step_ns              INTEGER NOT NULL DEFAULT 0,
    step_type            TEXT NOT NULL,                   -- method/wait/loop/pause/ti-to
    step_name            TEXT NOT NULL,
    method_ref           TEXT,                            -- SYS-001 / USR-xxx
    config_json          TEXT,
    sort_no              INTEGER NOT NULL DEFAULT 0,

    gmt_created          TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    creator              TEXT NOT NULL DEFAULT 'default',
    modifier             TEXT NOT NULL DEFAULT 'default',
    is_deleted           INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),

    FOREIGN KEY (sequence_id) REFERENCES exp_sequence(id) ON DELETE CASCADE,
    UNIQUE (sequence_id, step_uid)
);

CREATE INDEX idx_exp_sequence_step_sequence_id ON exp_sequence_step(sequence_id);
CREATE INDEX idx_exp_sequence_step_is_deleted ON exp_sequence_step(is_deleted);


CREATE TABLE exp_sequence_workspace (
    owner_user_id        TEXT NOT NULL PRIMARY KEY DEFAULT 'default',
    active_channel_index INTEGER NOT NULL DEFAULT 0,
    device_serial        TEXT,
    device_name          TEXT,
    total_channels       INTEGER NOT NULL DEFAULT 16,
    available_channels   INTEGER NOT NULL DEFAULT 3,
    selection_json       TEXT,                            -- {"0":"seq-uid",...}
    gmt_modified         TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    modifier             TEXT NOT NULL DEFAULT 'default'
);


DROP TRIGGER IF EXISTS trg_exp_sequence_gmt_modified;
CREATE TRIGGER trg_exp_sequence_gmt_modified
AFTER UPDATE ON exp_sequence
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE exp_sequence
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;

DROP TRIGGER IF EXISTS trg_exp_sequence_step_gmt_modified;
CREATE TRIGGER trg_exp_sequence_step_gmt_modified
AFTER UPDATE ON exp_sequence_step
FOR EACH ROW
WHEN NEW.gmt_modified = OLD.gmt_modified
BEGIN
    UPDATE exp_sequence_step
       SET gmt_modified = datetime('now', 'localtime')
     WHERE id = NEW.id;
END;

DROP VIEW IF EXISTS v_exp_sequence;
CREATE VIEW v_exp_sequence AS
SELECT *
FROM exp_sequence
WHERE is_deleted = 0;

DROP VIEW IF EXISTS v_exp_sequence_step;
CREATE VIEW v_exp_sequence_step AS
SELECT *
FROM exp_sequence_step
WHERE is_deleted = 0;
