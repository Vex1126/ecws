#!/usr/bin/env python3
"""Build method_library.db from db/*.sql for runtime use."""
import os
import sqlite3
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
DB_DIR = os.path.normpath(os.path.join(SCRIPT_DIR, ".."))

SQL_FILES = [
    "tables.ddl.sql",
    "init_method_catalog.sql",
    "init_dml_cv.sql",
    "init.dml.sql",
    "init_dml_remaining_25.sql",
]


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: build_method_library_db.py <output.db>", file=sys.stderr)
        return 1

    out = os.path.abspath(sys.argv[1])
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if os.path.exists(out):
        os.remove(out)

    conn = sqlite3.connect(out)
    conn.executescript("PRAGMA foreign_keys=OFF;")
    for name in SQL_FILES:
        path = os.path.join(DB_DIR, name)
        with open(path, encoding="utf-8") as fh:
            conn.executescript(fh.read())
        print("OK", name)

    count = conn.execute(
        "SELECT COUNT(*) FROM v_method_param_detail WHERE method_code='CV'"
    ).fetchone()[0]
    print("CV params:", count)
    conn.close()
    print("Wrote", out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
