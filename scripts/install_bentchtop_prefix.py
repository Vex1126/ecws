#!/usr/bin/env python3
"""Install prebuilt BentchtopCore + BentchtopPlatform artifacts into bentchtop-prefix.

This is a developer-only helper. The normal ec-host configure/build path only
consumes the installed package under ``bentchtop-prefix/<platform>``.
"""

from __future__ import annotations

import argparse
import os
import platform
import subprocess
import sys
from pathlib import Path
from typing import Sequence

SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parent
DEFAULT_SOURCE_ROOT = REPO_ROOT / ".deps" / "bentchtop"
PLATFORMS = ("windows", "ubuntu", "kylin", "mac")

sys.path.insert(0, str(SCRIPT_DIR))
from _common import load_local_env  # noqa: E402


def log(message: str) -> None:
    print(f"[bentchtop-prefix] {message}", flush=True)


def run_command(cmd: Sequence[str], *, cwd: Path | None = None) -> None:
    log("$ " + " ".join(str(part) for part in cmd))
    try:
        completed = subprocess.run(list(cmd), cwd=str(cwd) if cwd else None, check=False)
    except FileNotFoundError as exc:
        raise SystemExit(f"command not found: {cmd[0]}") from exc
    if completed.returncode != 0:
        raise SystemExit(completed.returncode)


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


def default_jobs() -> int:
    raw = os.environ.get("PROJECT_JOBS") or os.environ.get("CMAKE_BUILD_PARALLEL_LEVEL")
    if raw and raw.isdigit():
        return max(1, int(raw))
    return max(1, os.cpu_count() or 1)


def default_prefix() -> Path:
    raw = os.environ.get("BENTCHTOP_PREFIX", "").strip()
    return Path(raw).expanduser() if raw else REPO_ROOT / "bentchtop-prefix"


def package_config(prefix: Path, package: str) -> Path:
    return prefix / "lib" / "cmake" / package / f"{package}Config.cmake"


def package_ready(prefix: Path) -> bool:
    return (
        package_config(prefix, "BentchtopCore").is_file()
        and package_config(prefix, "BentchtopPlatform").is_file()
        and (prefix / "plugins" / "bentchtop").is_dir()
        and (prefix / "qml" / "Bentchtop").is_dir()
    )


def ensure_source(url: str, path: Path, *, update: bool) -> Path:
    if (path / ".git").is_dir():
        if update:
            run_command(["git", "-C", str(path), "pull", "--ff-only"])
        return path.resolve()
    if path.exists() and any(path.iterdir()):
        return path.resolve()
    path.parent.mkdir(parents=True, exist_ok=True)
    run_command(["git", "clone", "--depth", "1", url, str(path)])
    return path.resolve()


def install_bentchtop(args: argparse.Namespace) -> None:
    prefix_root = args.prefix.expanduser().resolve()
    platform_name = args.platform
    os_targets = args.os_targets or platform_name

    source_root = args.source_root.expanduser().resolve()
    core_dir = args.core_dir.expanduser().resolve() if args.core_dir else source_root / "BentchtopCore"
    platform_dir = (
        args.platform_dir.expanduser().resolve() if args.platform_dir else source_root / "BentchtopPlatform"
    )

    if args.clone:
        core_dir = ensure_source(args.core_url, core_dir, update=args.update_source)
        platform_dir = ensure_source(args.platform_url, platform_dir, update=args.update_source)

    platform_script = platform_dir / "scripts" / "run.py"
    if not platform_script.is_file():
        raise SystemExit(
            f"BentchtopPlatform script not found: {platform_script}\n"
            "Set --platform-dir or use --clone to fetch the upstream source."
        )
    if not (core_dir / "CMakeLists.txt").is_file():
        raise SystemExit(
            f"BentchtopCore source not found: {core_dir}\n"
            "Set --core-dir or use --clone to fetch the upstream source."
        )

    cmd = [
        sys.executable,
        str(platform_script),
        "all",
        f"--prefix={prefix_root}",
        f"--core-prefix={prefix_root}",
        f"--platform={platform_name}",
        f"--os-targets={os_targets}",
        f"--core-dir={core_dir}",
        f"--build-type={args.build_type}",
        f"-j={args.jobs}",
    ]
    if args.reinstall_core:
        cmd.append("--reinstall-core")
    run_command(cmd, cwd=platform_dir)

    installed_prefix = prefix_root / platform_name
    if not package_ready(installed_prefix):
        raise SystemExit(
            f"incomplete Bentchtop package at {installed_prefix}; expected Core/Platform CMake packages, "
            "qml/Bentchtop and plugins/bentchtop"
        )
    log(f"ready: {installed_prefix}")


def parse_args(argv: Sequence[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Build/install BentchtopCore + BentchtopPlatform into ec-host/bentchtop-prefix.",
    )
    parser.add_argument("--prefix", type=Path, default=default_prefix(), help="Install root (default: BENTCHTOP_PREFIX or ./bentchtop-prefix)")
    parser.add_argument("--platform", choices=PLATFORMS, default=default_platform_name(), help="Platform subtree to produce")
    parser.add_argument("--os-targets", default=None, help='Semicolon-separated platform trees, e.g. "windows;ubuntu"')
    parser.add_argument("--build-type", default=os.environ.get("PH_METER_BUILD_TYPE", "Release"), help="CMake build type")
    parser.add_argument("--jobs", "-j", type=int, default=default_jobs(), help="Parallel build jobs")
    parser.add_argument("--source-root", type=Path, default=DEFAULT_SOURCE_ROOT, help="Default clone root for upstream source")
    parser.add_argument("--core-dir", type=Path, default=None, help="Existing BentchtopCore source directory")
    parser.add_argument("--platform-dir", type=Path, default=None, help="Existing BentchtopPlatform source directory")
    parser.add_argument("--core-url", default=None, help="BentchtopCore git URL (required with --clone)")
    parser.add_argument("--platform-url", default=None, help="BentchtopPlatform git URL (required with --clone)")
    parser.add_argument("--clone", action="store_true", help="Clone upstream source when source dirs are missing")
    parser.add_argument("--update-source", action="store_true", help="Run git pull in existing cloned source dirs")
    parser.add_argument("--reinstall-core", action="store_true", help="Force BentchtopCore reinstall in upstream script")
    args = parser.parse_args(list(argv))
    if args.clone:
        missing = [name for name, value in (("--core-url", args.core_url), ("--platform-url", args.platform_url)) if not value]
        if missing:
            parser.error(f"--clone requires {' and '.join(missing)}")
    return args


def main(argv: Sequence[str]) -> int:
    load_local_env(REPO_ROOT)
    args = parse_args(argv)
    install_bentchtop(args)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
