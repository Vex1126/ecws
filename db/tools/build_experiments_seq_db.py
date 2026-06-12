#!/usr/bin/env python3
"""Build experiments_seq.db from SQL seeds for runtime use."""
import os
import sqlite3
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
DB_DIR = os.path.normpath(os.path.join(SCRIPT_DIR, ".."))

SQL_FILES = [
    "experiment_sequence.ddl.sql",
    "init_experiment_sequence_dml.sql",
]


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: build_experiments_seq_db.py <output.db>", file=sys.stderr)
        return 1

    out = os.path.abspath(sys.argv[1])
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if os.path.exists(out):
        os.remove(out)

    conn = sqlite3.connect(out)
    conn.executescript("PRAGMA foreign_keys=ON;")
    for name in SQL_FILES:
        path = os.path.join(DB_DIR, name)
        with open(path, encoding="utf-8") as fh:
            conn.executescript(fh.read())
        print("OK", name)

    count = conn.execute("SELECT COUNT(*) FROM exp_sequence WHERE is_deleted = 0").fetchone()[0]
    print("sequences:", count)
    conn.close()
    print("Wrote", out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
