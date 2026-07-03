#!/usr/bin/env python3
"""Build a pre-migrated platform.db for offline installers (no MSPlatform source tree on target)."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import re
import sqlite3
import sys
from datetime import date
from pathlib import Path


def migration_version(filename: str) -> int:
    m = re.match(r"^(\d+)_", filename)
    if not m:
        raise ValueError(f"invalid migration filename: {filename}")
    return int(m.group(1))


def ensure_schema_migrations(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        CREATE TABLE IF NOT EXISTS schema_migrations (
            module_id TEXT NOT NULL,
            version INTEGER NOT NULL,
            filename TEXT NOT NULL,
            applied_at TEXT NOT NULL DEFAULT (datetime('now')),
            PRIMARY KEY (module_id, version)
        );
        """
    )


def migration_applied(conn: sqlite3.Connection, module_id: str, version: int) -> bool:
    cur = conn.execute(
        "SELECT 1 FROM schema_migrations WHERE module_id=? AND version=? LIMIT 1",
        (module_id, version),
    )
    return cur.fetchone() is not None


def record_migration(conn: sqlite3.Connection, module_id: str, version: int, filename: str) -> None:
    conn.execute(
        "INSERT INTO schema_migrations (module_id, version, filename) VALUES (?, ?, ?)",
        (module_id, version, filename),
    )


def apply_sql(conn: sqlite3.Connection, sql: str) -> None:
    conn.executescript(sql)


def apply_module(conn: sqlite3.Connection, module_id: str, migrations_dir: Path, files: list[str]) -> None:
    if not migrations_dir.is_dir():
        raise FileNotFoundError(f"migrations dir missing: {migrations_dir}")
    for name in files:
        version = migration_version(name)
        if migration_applied(conn, module_id, version):
            continue
        path = migrations_dir / name
        sql = path.read_text(encoding="utf-8").strip()
        if sql:
            apply_sql(conn, sql)
        record_migration(conn, module_id, version, name)


def default_platform_name() -> str:
    system = platform.system()
    if system == "Windows":
        return "windows"
    if system == "Darwin":
        return "mac"
    os_release = Path("/etc/os-release")
    if os_release.is_file():
        text = os_release.read_text(encoding="utf-8", errors="ignore")
        if "kylin" in text.lower():
            return "kylin"
    return "ubuntu"


def bentchtop_plugin_migrations_root(prefix: Path) -> Path | None:
    candidates = [
        prefix / "plugins" / "bentchtop",
        prefix / default_platform_name() / "plugins" / "bentchtop",
    ]
    candidates.extend(prefix / name / "plugins" / "bentchtop" for name in ("windows", "ubuntu", "kylin", "mac"))
    seen: set[Path] = set()
    for candidate in candidates:
        if candidate in seen:
            continue
        seen.add(candidate)
        if candidate.is_dir():
            return candidate
    return None


def default_migrations_root() -> Path:
    prefix_env = os.environ.get("BENTCHTOP_PREFIX", "").strip()
    prefix = Path(prefix_env).expanduser() if prefix_env else Path(__file__).resolve().parent.parent / "bentchtop-prefix"
    plugin_root = bentchtop_plugin_migrations_root(prefix.resolve())
    if plugin_root is not None:
        return plugin_root

    # Development-only fallback for running this script before a package prefix is installed.
    # Product packaging passes --migrations-root from BENTCHTOP_PREFIX/plugins/bentchtop.
    for key in ("EC_HOST_BENTCHTOP_PLATFORM_SOURCE_DIR", "BENTCHTOP_PLATFORM_SOURCE_DIR"):
        env = os.environ.get(key, "").strip()
        if env:
            p = Path(env) / "modules"
            if p.is_dir():
                return p
    sibling = Path(__file__).resolve().parent.parent.parent / "BentchtopPlatform" / "modules"
    if sibling.is_dir():
        return sibling
    return sibling


def hash_password(password: str, salt: str) -> str:
    payload = (salt + password).encode("utf-8")
    return hashlib.sha256(payload).hexdigest()


def seed_default_admin(conn: sqlite3.Connection, password: str = "admin123") -> None:
    """Mirror SqliteUserRepository::seedInitialDataIfNeeded for offline installers."""
    cur = conn.execute("SELECT COUNT(*) FROM users")
    if cur.fetchone()[0] > 0:
        return

    today = date.today().isoformat()
    conn.execute(
        """
        INSERT OR IGNORE INTO role_permissions (role_id, permissions_json) VALUES
        (1, ?), (2, ?), (3, ?), (4, ?), (5, ?)
        """,
        ("{}", "{}", "{}", "{}", "{}"),
    )
    conn.execute(
        """
        INSERT INTO users (id, username, name, role_name, department, email, phone, status,
                           last_login, create_date, is_admin)
        VALUES (1, 'admin', '系统管理员', '管理员', '技术部', 'admin@lab.com',
                '138-0000-0001', '启用', '-', ?, 1)
        """,
        (today,),
    )
    conn.execute(
        "INSERT INTO user_permissions (user_id, permissions_json) VALUES (1, ?)",
        ("{}",),
    )
    salt = "0123456789abcdef0123456789abcdef"
    conn.execute(
        "INSERT OR REPLACE INTO user_credentials (user_id, salt, password_hash) VALUES (1, ?, ?)",
        (salt, hash_password(password, salt)),
    )
    conn.execute("UPDATE roles SET user_count = 1 WHERE id = 1")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--migrations-root", type=Path, default=None)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    root = args.migrations_root or default_migrations_root()
    if not root.is_dir():
        print(f"[seed_platform_db] migrations root not found: {root}", file=sys.stderr)
        return 1

    args.output.parent.mkdir(parents=True, exist_ok=True)
    if args.output.exists():
        args.output.unlink()

    conn = sqlite3.connect(str(args.output))
    try:
        conn.execute("PRAGMA foreign_keys = ON")
        ensure_schema_migrations(conn)

        apply_module(
            conn,
            "user_permission",
            root / "user_permission" / "migrations",
            ["001_initial_schema.sql", "002_seed_system_roles.sql", "003_functions.sql"],
        )
        apply_module(
            conn,
            "system_settings",
            root / "system_settings" / "migrations",
            ["001_initial_schema.sql"],
        )
        apply_module(
            conn,
            "audit_log",
            root / "audit_log" / "migrations",
            ["001_audit_records.sql", "002_add_tree_indexes.sql"],
        )
        seed_default_admin(conn)
        conn.commit()
    finally:
        conn.close()

    print(f"[seed_platform_db] OK: {args.output} ({args.output.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
