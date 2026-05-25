#!/usr/bin/env python3
# ============================================================================
# 文件名：build.py
# 功能：本机 CMake 配置与构建 ew_app；供仓库根 run.py 与命令行调用。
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


EW_APP_TARGET = "ew_app"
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
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            ok = result.returncode == 0
            _GENERATOR_PROBE_CACHE[generator] = ok
            return ok
    except OSError:
        _GENERATOR_PROBE_CACHE[generator] = False
        return False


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

        if os.environ.get("PH_METER_BUILD", "").strip():
            build_dir = Path(os.environ["PH_METER_BUILD"]).expanduser()
            if not build_dir.is_absolute():
                build_dir = (repo_root / build_dir).resolve()
        else:
            build_dir = (repo_root / f"build-{_platform_slug()}-{build_type}").resolve()

        jobs_raw = os.environ.get("PH_METER_JOBS", "").strip()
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


def _run(cmd: Sequence[str], *, cwd: Path) -> int:
    print("+", " ".join(cmd), flush=True)
    completed = subprocess.run(list(cmd), cwd=str(cwd))
    return int(completed.returncode)


def _maybe_lint(cfg: BuildConfig) -> int:
    if cfg.skip_lint:
        return 0
    # 仓库暂无统一 lint 驱动；保留开关供后续接入 clang-tidy/format。
    return 0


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
    qt_dir = os.environ.get("QTDIR", "").strip()
    if qt_dir:
        existing = os.environ.get("CMAKE_PREFIX_PATH", "").strip()
        merged = f"{qt_dir}{os.pathsep}{existing}" if existing else qt_dir
        cmd.append(f"-DCMAKE_PREFIX_PATH={merged}")
    qt5_dir = os.environ.get("Qt5_DIR", "").strip()
    if qt5_dir:
        cmd.append(f"-DQt5_DIR={qt5_dir}")
    prefix = os.environ.get("CMAKE_PREFIX_PATH", "").strip()
    if prefix and not qt_dir:
        cmd.append(f"-DCMAKE_PREFIX_PATH={prefix}")
    return _run(cmd, cwd=cfg.repo_root)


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
    build_cmd = [
        "cmake",
        "--build",
        str(cfg.build_dir),
        "--parallel",
        str(cfg.jobs),
        "--target",
        EW_APP_TARGET,
    ]
    return _run(build_cmd, cwd=cfg.repo_root)


def _find_ew_app(cfg: BuildConfig) -> Path | None:
    ext = ".exe" if os.name == "nt" else ""
    rel = Path("src") / "app" / f"{EW_APP_TARGET}{ext}"
    candidates = [
        cfg.build_dir / rel,
        cfg.build_dir / "src" / "app" / "Debug" / f"{EW_APP_TARGET}{ext}",
        cfg.build_dir / "src" / "app" / "Release" / f"{EW_APP_TARGET}{ext}",
        cfg.build_dir / "src" / "app" / "RelWithDebInfo" / f"{EW_APP_TARGET}{ext}",
    ]
    for path in candidates:
        if path.is_file():
            return path
    return None


def do_run(cfg: BuildConfig, argv: Sequence[str]) -> int:
    exe = _find_ew_app(cfg)
    if exe is None:
        print(f"error: {EW_APP_TARGET} not found under {cfg.build_dir}", file=sys.stderr)
        return 1
    cmd = [str(exe), *list(argv)]
    print("+", " ".join(cmd), flush=True)
    try:
        completed = subprocess.run(cmd, cwd=str(exe.parent))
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
            "  python scripts/build.py           Configure (if needed) and build ew_app\n"
            "  python scripts/build.py configure Force CMake configure\n"
            "  python scripts/build.py run       Build then run ew_app (extra args forwarded)\n"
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
