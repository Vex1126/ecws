#!/usr/bin/env python3
"""Resolve prebuilt BentchtopCore (L0) + BentchtopPlatform (L1) packages for ec-host."""

from __future__ import annotations

import os
import platform
import sys
from pathlib import Path


def log(message: str) -> None:
    print(f"[bentchtop] {message}", flush=True)


def _repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def use_bentchtop_packages() -> bool:
    raw = os.environ.get("MS_EC_USE_BENTCHTOP_PACKAGES", "ON").strip().upper()
    if raw in ("0", "OFF", "FALSE", "NO"):
        log("MS_EC_USE_BENTCHTOP_PACKAGES=OFF is no longer supported; ec-host requires L1/L0 packages.")
        sys.exit(1)
    return True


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


def package_config(prefix: Path, package: str) -> Path:
    return prefix / "lib" / "cmake" / package / f"{package}Config.cmake"


def resolve_bentchtop_prefix() -> Path:
    raw = os.environ.get("BENTCHTOP_PREFIX", "").strip()
    root = Path(raw).expanduser() if raw else _repo_root() / "bentchtop-prefix"
    root = root.resolve()

    candidates = [root, root / default_platform_name()]
    candidates.extend(root / name for name in ("windows", "ubuntu", "kylin", "mac"))

    seen: set[Path] = set()
    for candidate in candidates:
        if candidate in seen:
            continue
        seen.add(candidate)
        if package_config(candidate, "BentchtopPlatform").is_file():
            return candidate
    return root


def ensure_bentchtop_packages(*, build_type: str, jobs: int, force: bool = False) -> tuple[Path, Path]:
    """Validate and expose the prebuilt L0/L1 package prefix.

    ``build_type``, ``jobs`` and ``force`` are accepted for compatibility with
    the build driver. ec-host must not build BentchtopCore/BentchtopPlatform
    from source; those packages are produced from their upstream repositories
    and installed into ``bentchtop-prefix/<platform>``.
    """
    del build_type, jobs, force

    use_bentchtop_packages()
    prefix = resolve_bentchtop_prefix()
    missing = [
        str(path)
        for path in (
            package_config(prefix, "BentchtopCore"),
            package_config(prefix, "BentchtopPlatform"),
        )
        if not path.is_file()
    ]
    if missing:
        log("Missing prebuilt Bentchtop package config:")
        for path in missing:
            log(f"  {path}")
        log(
            "Install BentchtopCore and BentchtopPlatform from "
            "https://gitcode.com/keyi-zhiyi/BentchtopCore.git and "
            "https://gitcode.com/keyi-zhiyi/BentchtopPlatform.git into "
            "bentchtop-prefix/<platform> before configuring ec-host."
        )
        sys.exit(1)

    os.environ["BENTCHTOP_PREFIX"] = str(prefix)
    os.environ["BENTCHTOP_CORE_PREFIX"] = str(prefix)
    log(f"Using prebuilt Bentchtop Core+Platform at {prefix}")
    return prefix, prefix
