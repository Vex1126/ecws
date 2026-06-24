#!/usr/bin/env python3
"""Verify L1 platform.db username/password (SHA256(salt+password))."""
from __future__ import annotations

import hashlib
import sqlite3
import sys


def main() -> int:
    if len(sys.argv) != 4:
        print("usage: verify_platform_auth.py <platform.db> <user> <password>", file=sys.stderr)
        return 1

    db_path, user, password = sys.argv[1], sys.argv[2], sys.argv[3]
    conn = sqlite3.connect(db_path)
    try:
        row = conn.execute(
            "SELECT u.id, c.salt, c.password_hash FROM users u "
            "JOIN user_credentials c ON c.user_id=u.id WHERE u.username=? COLLATE NOCASE",
            (user,),
        ).fetchone()
    finally:
        conn.close()

    if not row:
        print("NO_USER")
        return 2

    _, salt, expected = row
    actual = hashlib.sha256((salt + password).encode("utf-8")).hexdigest()
    if actual == expected:
        print("OK")
        return 0
    print("BAD_PASSWORD")
    return 3


if __name__ == "__main__":
    raise SystemExit(main())
