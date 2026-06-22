#!/usr/bin/env python3
# ============================================================================
# 文件名：build.py
# 功能：本机 CMake 配置与构建 daemon；供仓库根 run.py 与命令行调用。
# 日期：2026-05-08
# ============================================================================
from __future__ import annotations

import os
import platform
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path
from typing import Sequence


DEFAULT_CMAKE_TARGET = "daemon"
DEFAULT_RUNTIME_BASENAME = "ecws-daemon"
LEGACY_RUNTIME_BASENAME = "ew_app"
_GENERATOR_PROBE_CACHE: dict[str, bool] = {}


def _repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def _platform_slug() -> str:
    system = platform.system().lower()
    if system == "darwin":
        return "macos"
    if system == "windows":
        return "win"
    return "linux"


def _default_jobs() -> int:
    n = os.environ.get("NUMBER_OF_PROCESSORS") or os.environ.get("CMAKE_BUILD_PARALLEL_LEVEL")
    if n and n.isdigit():
        return max(1, int(n))
    try:
        return max(1, os.cpu_count() or 1)
    except (OSError, TypeError):
        return 1


def _default_generator() -> str:
    explicit = os.environ.get("PH_METER_GENERATOR", "").strip()
    if explicit:
        return explicit
    if os.name == "nt":
        return _default_windows_generator()
    if shutil.which("ninja"):
        return "Ninja"
    return "Unix Makefiles"


def _build_target_name() -> str:
    raw = os.environ.get("PH_METER_TARGET", "").strip()
    return raw or DEFAULT_CMAKE_TARGET


def _runtime_basename() -> str:
    raw = os.environ.get("PH_METER_RUN_EXE", "").strip()
    return raw or DEFAULT_RUNTIME_BASENAME


def _default_windows_generator() -> str:
    """Pick the first Windows CMake generator that can configure a tiny C++ project."""
    candidates: list[str] = ["Ninja", "MinGW Makefiles", "NMake Makefiles"]
    if _has_visual_studio_2022():
        candidates.append("Visual Studio 17 2022")
    if _has_visual_studio_2019():
        candidates.append("Visual Studio 16 2019")

    # Keep order while deduplicating.
    seen: set[str] = set()
    ordered = [item for item in candidates if not (item in seen or seen.add(item))]
    if not ordered:
        return "Ninja"

    for generator in ordered:
        if _generator_works(generator):
            return generator
    return ordered[0]


def _has_visual_studio_2022() -> bool:
    roots = [
        Path("C:/Program Files/Microsoft Visual Studio/2022"),
        Path("C:/Program Files (x86)/Microsoft Visual Studio/2022"),
    ]
    return any(root.is_dir() for root in roots)


def _has_visual_studio_2019() -> bool:
    roots = [
        Path("C:/Program Files/Microsoft Visual Studio/2019"),
        Path("C:/Program Files (x86)/Microsoft Visual Studio/2019"),
    ]
    return any(root.is_dir() for root in roots)


def _generator_works(generator: str) -> bool:
    cached = _GENERATOR_PROBE_CACHE.get(generator)
    if cached is not None:
        return cached
    try:
        env = os.environ.copy()
        if os.name == "nt":
            mingw_bin = _discover_qt_mingw_bin()
            if mingw_bin is not None:
                old_path = env.get("PATH", "")
                env["PATH"] = os.pathsep.join([str(mingw_bin), old_path]) if old_path else str(mingw_bin)
        with tempfile.TemporaryDirectory(prefix="cmake-generator-probe-") as temp_dir:
            root = Path(temp_dir)
            src = root / "src"
            build = root / "build"
            src.mkdir(parents=True, exist_ok=True)
            (src / "CMakeLists.txt").write_text(
                "cmake_minimum_required(VERSION 3.21)\n"
                "project(generator_probe LANGUAGES CXX)\n"
                "add_executable(generator_probe main.cpp)\n",
                encoding="utf-8",
            )
            (src / "main.cpp").write_text("int main() { return 0; }\n", encoding="utf-8")
            result = subprocess.run(
                ["cmake", "-S", str(src), "-B", str(build), "-G", generator],
                env=env,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            ok = result.returncode == 0
            _GENERATOR_PROBE_CACHE[generator] = ok
            return ok
    except OSError:
        _GENERATOR_PROBE_CACHE[generator] = False
        return False


def _cache_value(build_dir: Path, key: str) -> str:
    cache = build_dir / "CMakeCache.txt"
    if not cache.is_file():
        return ""
    prefix = f"{key}:"
    try:
        for line in cache.read_text(encoding="utf-8", errors="ignore").splitlines():
            if not line.startswith(prefix):
                continue
            if "=" not in line:
                continue
            return line.split("=", 1)[1].strip()
    except OSError:
        return ""
    return ""


def _discover_qt_mingw_bin() -> Path | None:
    tools_root = Path("C:/Qt/Tools")
    if not tools_root.is_dir():
        return None
    candidates = sorted(tools_root.glob("mingw*_64/bin"), reverse=True)
    for bin_dir in candidates:
        if (bin_dir / "c++.exe").is_file() and (bin_dir / "mingw32-make.exe").is_file():
            return bin_dir
    return None


def _build_env(cfg: BuildConfig) -> dict[str, str]:
    env = os.environ.copy()
    if os.name != "nt":
        return env

    path_entries: list[str] = []

    def push(path_text: str) -> None:
        if not path_text:
            return
        p = Path(path_text.strip())
        if not p.is_absolute():
            return
        if p.is_file():
            p = p.parent
        if p.is_dir():
            path_entries.append(str(p))

    # Prefer toolchain paths from CMake cache if available.
    push(_cache_value(cfg.build_dir, "CMAKE_CXX_COMPILER"))
    push(_cache_value(cfg.build_dir, "CMAKE_C_COMPILER"))
    push(_cache_value(cfg.build_dir, "CMAKE_MAKE_PROGRAM"))
    qt6_dir = _cache_value(cfg.build_dir, "Qt6_DIR")
    if qt6_dir:
        push(str((Path(qt6_dir) / ".." / ".." / "bin").resolve()))
    qt5_dir = _cache_value(cfg.build_dir, "Qt5_DIR")
    if qt5_dir:
        push(str((Path(qt5_dir) / ".." / ".." / "bin").resolve()))
    for prefix in _cache_value(cfg.build_dir, "CMAKE_PREFIX_PATH").split(os.pathsep):
        if not prefix.strip():
            continue
        p = Path(prefix.strip())
        push(str((p / "bin").resolve()))

    # Fallback for fresh configure where cache doesn't exist yet.
    if "mingw" in cfg.generator.lower():
        mingw_bin = _discover_qt_mingw_bin()
        if mingw_bin is not None:
            path_entries.append(str(mingw_bin))

    deduped: list[str] = []
    seen: set[str] = set()
    for entry in path_entries:
        norm = os.path.normcase(os.path.normpath(entry))
        if norm in seen:
            continue
        seen.add(norm)
        deduped.append(entry)

    if deduped:
        old_path = env.get("PATH", "")
        env["PATH"] = os.pathsep.join([*deduped, old_path]) if old_path else os.pathsep.join(deduped)
    return env


@dataclass(frozen=True)
class BuildConfig:
    """CMake / build paths derived from environment (PH_METER_* 与 Qt 相关变量)."""

    repo_root: Path
    build_dir: Path
    build_type: str
    generator: str
    jobs: int
    skip_lint: bool

    @staticmethod
    def _parse_bool(raw: str) -> bool:
        return raw.strip().lower() in ("1", "true", "yes", "on")

    @classmethod
    def from_env(cls) -> BuildConfig:
        repo_root = _repo_root()
        build_type = os.environ.get("PH_METER_BUILD_TYPE", "Debug").strip()
        if build_type not in ("Debug", "Release", "RelWithDebInfo", "MinSizeRel"):
            build_type = "Debug"

        if os.environ.get("PROJECT_BUILD", "").strip():
            build_dir = Path(os.environ["PROJECT_BUILD"]).expanduser()
            if not build_dir.is_absolute():
                build_dir = (repo_root / build_dir).resolve()
        else:
            build_dir = (repo_root / f"build-{_platform_slug()}-{build_type}").resolve()

        jobs_raw = os.environ.get("PROJECT_JOBS", "").strip()
        jobs = int(jobs_raw) if jobs_raw.isdigit() else _default_jobs()

        skip_lint = cls._parse_bool(os.environ.get("PH_METER_SKIP_LINT", ""))

        return cls(
            repo_root=repo_root,
            build_dir=build_dir,
            build_type=build_type,
            generator=_default_generator(),
            jobs=max(1, jobs),
            skip_lint=skip_lint,
        )

    def print_summary(self, label: str) -> None:
        print(f"[{label}] repo_root={self.repo_root}")
        print(f"[{label}] build_dir={self.build_dir}")
        print(f"[{label}] build_type={self.build_type} generator={self.generator} jobs={self.jobs}")
        qt_dir = os.environ.get("QTDIR", "").strip()
        qt5_dir = os.environ.get("Qt5_DIR", "").strip()
        if qt_dir:
            print(f"[{label}] QTDIR={qt_dir}")
        if qt5_dir:
            print(f"[{label}] Qt5_DIR={qt5_dir}")


def _run(cmd: Sequence[str], *, cwd: Path, env: dict[str, str] | None = None) -> int:
    print("+", " ".join(cmd), flush=True)
    completed = subprocess.run(list(cmd), cwd=str(cwd), env=env)
    return int(completed.returncode)


def _maybe_lint(cfg: BuildConfig) -> int:
    if cfg.skip_lint:
        return 0
    # 仓库暂无统一 lint 驱动；保留开关供后续接入 clang-tidy/format。
    return 0


def _bentchtop_prefixes(cfg: BuildConfig) -> tuple[str, str]:
    """Ensure L0/L1 install prefixes; return (core_prefix, platform_prefix) as strings."""
    from bentchtop_packages import ensure_bentchtop_packages, use_bentchtop_packages

    if not use_bentchtop_packages():
        return "", os.environ.get("BENTCHTOP_PREFIX", "").strip()
    force = os.environ.get("EC_HOST_REINSTALL_BENTCHTOP", "").strip().lower() in (
        "1",
        "true",
        "yes",
        "on",
    )
    core_prefix, platform_prefix = ensure_bentchtop_packages(
        build_type=cfg.build_type,
        jobs=cfg.jobs,
        force=force,
    )
    return str(core_prefix), str(platform_prefix)


def _configure_cmake(cfg: BuildConfig) -> int:
    if os.name == "nt" and not _generator_works(cfg.generator):
        print(
            "error: no usable CMake build toolchain detected for generator "
            f"{cfg.generator!r}.",
            file=sys.stderr,
        )
        print(
            "hint: install one of: (1) Visual Studio 2022 C++ build tools, "
            "(2) Ninja + compiler, (3) MinGW-w64; then reopen terminal and rerun.",
            file=sys.stderr,
        )
        print(
            "hint: you can force a generator via PH_METER_GENERATOR, "
            "e.g. set PH_METER_GENERATOR=NMake Makefiles",
            file=sys.stderr,
        )
        return 1
    cmd: list[str] = [
        "cmake",
        "-S",
        str(cfg.repo_root),
        "-B",
        str(cfg.build_dir),
        "-G",
        cfg.generator,
        f"-DCMAKE_BUILD_TYPE={cfg.build_type}",
    ]
    core_prefix, platform_prefix = _bentchtop_prefixes(cfg)

    qt_dir = os.environ.get("QTDIR", "").strip()
    qt5_dir = os.environ.get("Qt5_DIR", "").strip()
    qt6_dir = os.environ.get("Qt6_DIR", "").strip()
    if qt5_dir:
        cmd.append(f"-DQt5_DIR={qt5_dir}")
    if qt6_dir:
        cmd.append(f"-DQt6_DIR={qt6_dir}")
    prefix = os.environ.get("CMAKE_PREFIX_PATH", "").strip()
    prefix_parts: list[str] = []
    if core_prefix:
        prefix_parts.append(core_prefix)
    if platform_prefix:
        prefix_parts.append(platform_prefix)
    if prefix:
        prefix_parts.append(prefix)
    if qt_dir and not prefix_parts:
        prefix_parts.append(qt_dir)
    elif qt_dir:
        prefix_parts.insert(0, qt_dir)
    if prefix_parts:
        cmd.append(f"-DCMAKE_PREFIX_PATH={os.pathsep.join(prefix_parts)}")
    if platform_prefix:
        cmd.append(f"-DBENTCHTOP_PREFIX={platform_prefix}")
    if core_prefix:
        cmd.append(f"-DBENTCHTOP_CORE_PREFIX={core_prefix}")
    return _run(cmd, cwd=cfg.repo_root, env=_build_env(cfg))


def _cached_generator(build_dir: Path) -> str:
    cache = build_dir / "CMakeCache.txt"
    if not cache.is_file():
        return ""
    try:
        for line in cache.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.startswith("CMAKE_GENERATOR:INTERNAL="):
                return line.split("=", 1)[1].strip()
    except OSError:
        return ""
    return ""


def _reset_cache_for_generator_switch(cfg: BuildConfig) -> None:
    cached = _cached_generator(cfg.build_dir)
    if not cached or cached == cfg.generator:
        return
    print(
        f"[build] generator changed: {cached} -> {cfg.generator}, "
        f"clearing CMake cache in {cfg.build_dir}",
        flush=True,
    )
    cache = cfg.build_dir / "CMakeCache.txt"
    if cache.exists():
        cache.unlink()
    cmake_files = cfg.build_dir / "CMakeFiles"
    if cmake_files.is_dir():
        shutil.rmtree(cmake_files, ignore_errors=True)


def cmd_build(cfg: BuildConfig, _forward: Sequence[str] | None) -> int:
    rc = _maybe_lint(cfg)
    if rc != 0:
        return rc

    cfg.build_dir.mkdir(parents=True, exist_ok=True)
    _reset_cache_for_generator_switch(cfg)
    rc = _configure_cmake(cfg)
    if rc != 0:
        return rc
    build_target = _build_target_name()
    build_cmd = [
        "cmake",
        "--build",
        str(cfg.build_dir),
        "--parallel",
        str(cfg.jobs),
        "--target",
        build_target,
    ]
    return _run(build_cmd, cwd=cfg.repo_root, env=_build_env(cfg))


def _find_runtime_executable(cfg: BuildConfig) -> Path | None:
    ext = ".exe" if os.name == "nt" else ""
    runtime_name = _runtime_basename()
    build_target = _build_target_name()
    rel = Path("src") / "app" / f"{runtime_name}{ext}"
    candidates = [
        cfg.build_dir / "bin" / f"{runtime_name}{ext}",
        cfg.build_dir / "bin" / f"{build_target}{ext}",
        cfg.build_dir / rel,
        cfg.build_dir / "src" / "app" / "Debug" / f"{runtime_name}{ext}",
        cfg.build_dir / "src" / "app" / "Release" / f"{runtime_name}{ext}",
        cfg.build_dir / "src" / "app" / "RelWithDebInfo" / f"{runtime_name}{ext}",
        # Legacy fallback for older branches still using ew_app.
        cfg.build_dir / "bin" / f"{LEGACY_RUNTIME_BASENAME}{ext}",
        cfg.build_dir / "src" / "app" / f"{LEGACY_RUNTIME_BASENAME}{ext}",
        cfg.build_dir / "src" / "app" / "Debug" / f"{LEGACY_RUNTIME_BASENAME}{ext}",
        cfg.build_dir / "src" / "app" / "Release" / f"{LEGACY_RUNTIME_BASENAME}{ext}",
        cfg.build_dir / "src" / "app" / "RelWithDebInfo" / f"{LEGACY_RUNTIME_BASENAME}{ext}",
    ]
    for path in candidates:
        if path.is_file():
            return path
    return None


def _runtime_env(cfg: BuildConfig, exe: Path) -> dict[str, str]:
    env = _build_env(cfg)
    path_sep = os.pathsep
    entries: list[str] = [str(exe.parent)]

    def _append_path(raw: str) -> None:
        text = raw.strip()
        if not text:
            return
        p = Path(text)
        if p.name.lower() == "bin" and p.is_dir():
            entries.append(str(p))
            return
        bin_dir = p / "bin"
        if bin_dir.is_dir():
            entries.append(str(bin_dir))

    for key in ("QTDIR", "Qt6_DIR", "Qt5_DIR"):
        _append_path(env.get(key, ""))
    for item in env.get("CMAKE_PREFIX_PATH", "").split(path_sep):
        _append_path(item)

    deduped: list[str] = []
    seen: set[str] = set()
    for item in entries:
        key = os.path.normcase(item)
        if key in seen:
            continue
        seen.add(key)
        deduped.append(item)
    if deduped:
        old_path = env.get("PATH", "")
        env["PATH"] = path_sep.join([*deduped, old_path]) if old_path else path_sep.join(deduped)
    return env


def do_run(cfg: BuildConfig, argv: Sequence[str]) -> int:
    exe = _find_runtime_executable(cfg)
    if exe is None:
        runtime_name = _runtime_basename()
        build_target = _build_target_name()
        print(
            f"error: runtime executable not found under {cfg.build_dir} "
            f"(target={build_target}, exe={runtime_name})",
            file=sys.stderr,
        )
        return 1
    cmd = [str(exe), *list(argv)]
    print("+", " ".join(cmd), flush=True)
    try:
        completed = subprocess.run(cmd, cwd=str(exe.parent), env=_runtime_env(cfg, exe))
    except KeyboardInterrupt:
        print("\ninterrupted by user (Ctrl+C)", file=sys.stderr, flush=True)
        return 130
    return int(completed.returncode)


def _cli(argv: list[str]) -> int:
    from _common import load_local_env  # noqa: E402

    load_local_env()
    cfg = BuildConfig.from_env()
    if not argv:
        cfg.print_summary("build")
        return cmd_build(cfg, None)
    sub = argv[0].lower()
    rest = argv[1:]
    if sub in ("-h", "--help", "help"):
        print(
            "Usage:\n"
            "  python scripts/build.py           Configure (if needed) and build daemon\n"
            "  python scripts/build.py configure Force CMake configure\n"
            "  python scripts/build.py run       Build then run host-daemon (extra args forwarded)\n"
            "\n"
            "Optional env overrides:\n"
            "  PH_METER_TARGET   CMake target name (default: daemon)\n"
            "  PH_METER_RUN_EXE  Runtime executable basename (default: ecws-daemon)\n"
            "  MS_EC_USE_BENTCHTOP_PACKAGES  OFF to skip L0/L1 find_package\n"
            "  BENTCHTOP_PREFIX / BENTCHTOP_CORE_PREFIX  L1/L0 install prefixes\n"
            "  EC_HOST_REINSTALL_BENTCHTOP  1 to force rebuild L0/L1 packages\n"
        )
        return 0
    if sub == "configure":
        cfg.print_summary("configure")
        return _configure_cmake(cfg)
    if sub == "run":
        cfg.print_summary("run")
        rc = cmd_build(cfg, None)
        if rc != 0:
            return rc
        return do_run(cfg, rest)
    print(f"error: unknown command {argv[0]!r}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(_cli(sys.argv[1:]))
