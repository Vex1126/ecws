#!/usr/bin/env python3
# ============================================================================
# 文件名：run.py
# 功能：仓库根独立运行入口。先调用 scripts/build.py 的本机构建链，再启动应用。
# 用法：
#   python run.py                # 增量构建后直接启动应用
#   python run.py [args...]      # 透传额外参数给 host-daemon
# 关键环境变量：
#   QTDIR / Qt6_DIR / Qt5_DIR / CMAKE_PREFIX_PATH  Qt 安装路径（与 scripts/build.py 一致）
#   PROJECT_BUILD                        构建目录（默认 = repo/build-<plat>-<Type>）
#   PH_METER_BUILD_TYPE                  Debug | Release | RelWithDebInfo（默认 Debug）
#   PROJECT_JOBS                         并行 jobs（默认 nproc）
#   PH_METER_SKIP_LINT                   1 时跳过构建前 lint
#   PH_METER_FULLSCREEN                  1/true/yes/on 时强制全屏
#   PH_METER_TARGET                      CMake 目标名（默认 daemon）
#   PH_METER_RUN_EXE                     运行文件名（默认 host-daemon）
# 退出码：0 = 成功；1 = 构建或运行失败；2 = 调用方式错误
# 替代品：python scripts/build.py run（已拆分）
# 日期：2026-04-21
# ============================================================================
from __future__ import annotations

import importlib.util
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any, Sequence


def _daemon_identity_from_config(build_dir: Path | None = None) -> tuple[str, str]:
    """Read (executableBasename, lockFileBasename) from staged supervisor.json."""
    exe = os.environ.get("PH_METER_RUN_EXE", "ecws-daemon")
    lock = "ecws_daemon.lock"
    candidates: list[Path] = []
    if build_dir is not None:
        candidates.append(build_dir / "bin" / "config" / "daemon" / "supervisor.json")
    repo = Path(__file__).resolve().parent.parent
    candidates.append(repo / "src" / "platform" / "qt-daemon" / "config" / "daemon" / "supervisor.json")
    for path in candidates:
        if not path.is_file():
            continue
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
            identity = data.get("identity") or {}
            exe = identity.get("executableBasename") or exe
            lock = identity.get("lockFileBasename") or lock
            break
        except (OSError, json.JSONDecodeError):
            continue
    return exe, lock


SCRIPTS_DIR = Path(__file__).resolve().parent / "scripts"
sys.path.insert(0, str(SCRIPTS_DIR))

from _common import load_local_env  # noqa: E402


def _load_scripts_build() -> Any:
    """Load ``scripts/build.py`` by path so we never import stdlib / PyPI ``build``."""
    path = SCRIPTS_DIR / "build.py"
    if not path.is_file():
        raise FileNotFoundError(str(path))
    module_name = "ew_col_qt_scripts_build"
    spec = importlib.util.spec_from_file_location(module_name, path)
    if spec is None or spec.loader is None:
        raise ImportError(f"Cannot load build driver from {path}")
    module = importlib.util.module_from_spec(spec)
    # Required so dataclasses / typing under exec_module see a real sys.modules entry (e.g. Py 3.14).
    sys.modules[module_name] = module
    spec.loader.exec_module(module)
    return module


build_module = _load_scripts_build()


HELP_TEXT = """\
run.py - Build then launch host-daemon from the repo root

Usage:
  python run.py                Incremental build, then launch the app
  python run.py [args...]      Forward extra args to host-daemon
  python run.py --cleanup-stale-lock [args...]
                            Kill stale host-daemon processes and remove lock
                            before launch (alias: --force-master)

Key environment variables:
  QTDIR / Qt6_DIR / Qt5_DIR
                         Qt install root or Qt CMake config dir
  PROJECT_BUILD          Build dir (default matches scripts/build.py)
  PH_METER_BUILD_TYPE    Debug | Release | RelWithDebInfo (default: Debug)
  PROJECT_JOBS           Parallel jobs (default: nproc / NUMBER_OF_PROCESSORS)
  PH_METER_SKIP_LINT     Set to 1 to skip lint before build
  PH_METER_TARGET        CMake target name (default: daemon)
  PH_METER_RUN_EXE       Runtime executable basename (default: host-daemon)
  MS_EC_USE_BENTCHTOP_PACKAGES  OFF to skip L0/L1 find_package (shell-only build)
  BENTCHTOP_PREFIX / BENTCHTOP_CORE_PREFIX  L1/L0 install prefixes (.local.env)
  BENTCHTOP_CORE_DIR / BENTCHTOP_PLATFORM_DIR  L0/L1 source (auto build+install if missing)
  EC_HOST_REINSTALL_BENTCHTOP  1 to force rebuild L0/L1 packages
  PH_METER_FULLSCREEN    Read by the app at runtime: 1/true/yes/on => fullscreen +
                         frameless. Otherwise the app default is 1280x800 windowed,
                         unless lscpu reports an ARM Cortex CPU.

Run options (handled by run.py, not forwarded):
  --cleanup-stale-lock, --force-master
                         Cleanup host-daemon lock/processes before launch.
"""


def _cleanup_stale_master_lock() -> None:
    """Best-effort cleanup so current run can become master and show UI."""
    build_dir = os.environ.get("PROJECT_BUILD")
    build_path = Path(build_dir) if build_dir else None
    exe_base, lock_name = _daemon_identity_from_config(build_path)
    proc_name = f"{exe_base}.exe" if os.name == "nt" else exe_base
    kill_cmd = ["taskkill", "/IM", proc_name, "/F"] if os.name == "nt" else ["pkill", "-f", exe_base]
    subprocess.run(kill_cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)

    lock_path = Path(tempfile.gettempdir()) / lock_name
    try:
        if lock_path.exists():
            lock_path.unlink()
            print(f"[run] removed stale lock: {lock_path}")
    except OSError as exc:
        print(f"[run] warning: failed to remove lock {lock_path}: {exc}", file=sys.stderr)


def _extract_run_options(argv: Sequence[str]) -> tuple[list[str], bool]:
    cleanup = False
    forwarded: list[str] = []
    for arg in argv:
        if arg in ("--cleanup-stale-lock", "--force-master"):
            cleanup = True
            continue
        forwarded.append(arg)
    return forwarded, cleanup


def main(argv: Sequence[str]) -> int:
    run_argv, cleanup_first = _extract_run_options(argv)
    if run_argv:
        cmd_arg = run_argv[0]
        if cmd_arg in ("-h", "--help") or cmd_arg.lower() == "help":
            print(HELP_TEXT)
            return 0

    load_local_env()
    if cleanup_first:
        _cleanup_stale_master_lock()
    cfg = build_module.BuildConfig.from_env()
    cfg.print_summary("run")

    rc = build_module.cmd_build(cfg, None)
    if rc != 0:
        return rc
    return build_module.do_run(cfg, run_argv)


if __name__ == "__main__":
    try:
        raise SystemExit(main(sys.argv[1:]))
    except KeyboardInterrupt:
        print("\ninterrupted by user (Ctrl+C)", file=sys.stderr, flush=True)
        raise SystemExit(130)
