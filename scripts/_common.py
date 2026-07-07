#!/usr/bin/env python3
# ============================================================================
# 文件名：_common.py
# 功能：脚本共享逻辑；提供 load_local_env() 从仓库根 .local.env 注入环境变量。
# 日期：2026-05-08
# ============================================================================
from __future__ import annotations

import os
from pathlib import Path


def _path_key(path: str) -> str:
    """Normalize a path for duplicate detection (Windows: case-insensitive)."""
    try:
        expanded = os.path.normpath(os.path.expanduser(path.strip()))
        return os.path.normcase(expanded)
    except (OSError, ValueError):
        return path


def _merge_path_add(prepend_dirs: list[str], existing_path: str) -> str:
    """Prepend directories to PATH without duplicate entries (normalized)."""
    sep = os.pathsep
    seen: set[str] = set()
    ordered: list[str] = []

    def push(entry: str) -> None:
        entry = entry.strip()
        if not entry:
            return
        key = _path_key(entry)
        if key in seen:
            return
        seen.add(key)
        ordered.append(entry)

    for entry in prepend_dirs:
        push(entry)
    for entry in existing_path.split(sep) if existing_path else []:
        push(entry)
    return sep.join(ordered)


def load_local_env(repo_root: Path | None = None) -> None:
    """Load ``<repo_root>/.local.env`` into ``os.environ``.

    Contract matches repo root ``.local.env`` / ``.local.env.example``:

    - ``KEY=VALUE`` lines override existing variables (except ``PATH_ADD``).
    - Empty lines and ``#`` comments are ignored.
    - ``PATH_ADD``: list separated by ``os.pathsep``; each directory is prepended
      ahead of ``PATH`` without duplicates (normalized paths).
    """
    if repo_root is None:
        repo_root = Path(__file__).resolve().parent.parent
    env_path = repo_root / ".local.env"
    if not env_path.is_file():
        return

    locked_keys = {
        key.strip()
        for key in os.environ.get("EC_HOST_LOCKED_ENV_KEYS", "").split(os.pathsep)
        if key.strip()
    }

    text = env_path.read_text(encoding="utf-8-sig")
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()
        if key in locked_keys and key in os.environ:
            continue
        if key == "PATH_ADD":
            prepend = [p for p in value.split(os.pathsep) if p.strip()]
            os.environ["PATH"] = _merge_path_add(prepend, os.environ.get("PATH", ""))
            continue
        os.environ[key] = value
