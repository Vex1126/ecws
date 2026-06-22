#!/usr/bin/env python3
"""Ensure BentchtopCore (L0) and BentchtopPlatform (L1) install prefixes for ec-host."""

from __future__ import annotations

import os
import platform
import shutil
import subprocess
import sys
from pathlib import Path


def log(message: str) -> None:
    print(f"[bentchtop] {message}", flush=True)


def _repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def use_bentchtop_packages() -> bool:
    raw = os.environ.get("MS_EC_USE_BENTCHTOP_PACKAGES", "ON").strip().upper()
    return raw not in ("0", "OFF", "FALSE", "NO")


def resolve_core_dir() -> Path:
    env = os.environ.get("BENTCHTOP_CORE_DIR", "").strip()
    if env:
        return Path(env).expanduser().resolve()
    sibling = _repo_root().parent / "MSPlatform" / "MSPlatformCore"
    if sibling.is_dir():
        return sibling.resolve()
    return (_repo_root().parent / "BentchtopCore").resolve()


def resolve_platform_dir() -> Path:
    env = os.environ.get("BENTCHTOP_PLATFORM_DIR", "").strip()
    if env:
        return Path(env).expanduser().resolve()
    sibling = _repo_root().parent / "MSPlatform" / "MSCommonSuite"
    if sibling.is_dir():
        return sibling.resolve()
    return (_repo_root().parent / "BentchtopPlatform").resolve()


def default_core_prefix(platform_dir: Path) -> Path:
    env = os.environ.get("BENTCHTOP_CORE_PREFIX", "").strip()
    if env:
        return Path(env).expanduser().resolve()
    return (platform_dir / "build" / "core-prefix").resolve()


def default_platform_prefix(platform_dir: Path) -> Path:
    env = os.environ.get("BENTCHTOP_PREFIX", "").strip()
    if env:
        return Path(env).expanduser().resolve()
    return (platform_dir / "build" / "platform-prefix").resolve()


def core_package_config(prefix: Path) -> Path:
    return prefix / "lib" / "cmake" / "BentchtopCore" / "BentchtopCoreConfig.cmake"


def platform_package_config(prefix: Path) -> Path:
    return prefix / "lib" / "cmake" / "BentchtopPlatform" / "BentchtopPlatformConfig.cmake"


def find_qt6_cmake_path() -> Path | None:
    for candidate in (
        os.environ.get("QT6_CMAKE_DIR"),
        os.environ.get("CMAKE_PREFIX_PATH"),
        os.environ.get("QTDIR"),
    ):
        if not candidate:
            continue
        for part in candidate.split(os.pathsep):
            path = Path(part).expanduser()
            if (path / "Qt6Config.cmake").exists():
                return path
            qt6_dir = path / "lib" / "cmake" / "Qt6"
            if (qt6_dir / "Qt6Config.cmake").exists():
                return qt6_dir

    qmake = shutil.which("qmake6") or shutil.which("qmake")
    if qmake:
        try:
            prefix = subprocess.check_output([qmake, "-query", "QT_INSTALL_PREFIX"], text=True).strip()
            libs = subprocess.check_output([qmake, "-query", "QT_INSTALL_LIBS"], text=True).strip()
            for candidate in (Path(libs) / "cmake" / "Qt6", Path(prefix) / "lib" / "cmake" / "Qt6"):
                if (candidate / "Qt6Config.cmake").exists():
                    return candidate
        except (subprocess.CalledProcessError, OSError):
            pass

    system = platform.system()
    globs: list[str] = []
    if system == "Windows":
        globs.extend(str(p) for p in Path.home().glob("Qt/*/mingw_64/lib/cmake/Qt6"))
        globs.extend(str(p) for p in Path("D:/Qt").glob("*/mingw_64/lib/cmake/Qt6"))
        globs.extend(str(p) for p in Path.home().glob("Qt/*/msvc2019_64/lib/cmake/Qt6"))
        globs.extend(str(p) for p in Path.home().glob("Qt/*/msvc2022_64/lib/cmake/Qt6"))
    elif system == "Darwin":
        globs.extend(["/opt/homebrew/opt/qt/lib/cmake/Qt6", "/usr/local/opt/qt/lib/cmake/Qt6"])
    else:
        globs.extend(["/usr/lib/x86_64-linux-gnu/cmake/Qt6", "/usr/lib/cmake/Qt6"])

    for pattern in globs:
        path = Path(pattern)
        if (path / "Qt6Config.cmake").exists():
            return path
    return None


def run_command(cmd: list[str], *, cwd: Path | None = None) -> None:
    log("$ " + " ".join(cmd))
    result = subprocess.run(cmd, cwd=cwd, check=False)
    if result.returncode != 0:
        raise subprocess.CalledProcessError(result.returncode, cmd)


def ensure_core_package(
    core_src: Path,
    prefix: Path,
    *,
    build_type: str,
    qt6_cmake: Path,
    jobs: int,
    force: bool = False,
) -> None:
    config = core_package_config(prefix)
    if config.is_file() and not force:
        log(f"Using installed BentchtopCore at {prefix}")
        return
    if not (core_src / "CMakeLists.txt").is_file():
        log(f"BentchtopCore source not found: {core_src} (set BENTCHTOP_CORE_DIR)")
        sys.exit(1)

    core_build = core_src / "build-sdk"
    if os.environ.get("BENTCHTOP_CORE_BUILD_DIR", "").strip():
        core_build = Path(os.environ["BENTCHTOP_CORE_BUILD_DIR"]).expanduser().resolve()

    log(f"Building and installing BentchtopCore → {prefix}")
    prefix.mkdir(parents=True, exist_ok=True)
    core_build.mkdir(parents=True, exist_ok=True)
    run_command(
        [
            "cmake",
            "-S",
            str(core_src),
            "-B",
            str(core_build),
            f"-DCMAKE_BUILD_TYPE={build_type}",
            f"-DCMAKE_INSTALL_PREFIX={prefix}",
            f"-DQt6_DIR={qt6_cmake}",
            "-DBENTCHTOP_BUILD_DAEMON=OFF",
            "-DBENTCHTOP_ENABLE_PACKAGING=ON",
            "-DBENTCHTOP_BUILD_QDOC=OFF",
        ]
    )
    run_command(["cmake", "--build", str(core_build), "--parallel", str(jobs)])
    run_command(["cmake", "--install", str(core_build)])
    if not config.is_file():
        log(f"BentchtopCore install failed: missing {config}")
        sys.exit(1)


def ensure_platform_package(
    platform_src: Path,
    core_src: Path,
    prefix: Path,
    *,
    core_prefix: Path,
    build_type: str,
    qt6_cmake: Path,
    jobs: int,
    force: bool = False,
) -> None:
    config = platform_package_config(prefix)
    if config.is_file() and not force:
        log(f"Using installed BentchtopPlatform at {prefix}")
        return
    if not (platform_src / "CMakeLists.txt").is_file():
        log(f"BentchtopPlatform source not found: {platform_src} (set BENTCHTOP_PLATFORM_DIR)")
        sys.exit(1)

    platform_build = platform_src / "build" / "platform-build"
    if os.environ.get("BENTCHTOP_PLATFORM_BUILD_DIR", "").strip():
        platform_build = Path(os.environ["BENTCHTOP_PLATFORM_BUILD_DIR"]).expanduser().resolve()

    log(f"Building and installing BentchtopPlatform → {prefix}")
    prefix.mkdir(parents=True, exist_ok=True)
    platform_build.mkdir(parents=True, exist_ok=True)
    run_command(
        [
            "cmake",
            "-S",
            str(platform_src),
            "-B",
            str(platform_build),
            f"-DCMAKE_BUILD_TYPE={build_type}",
            f"-DCMAKE_INSTALL_PREFIX={prefix}",
            f"-DCMAKE_PREFIX_PATH={core_prefix}",
            f"-DQt6_DIR={qt6_cmake}",
            f"-DBENTCHTOP_CORE_DIR={core_src}",
            "-DBENTCHTOP_ENABLE_PACKAGING=ON",
            "-DBENTCHTOP_BUILD_MODULE_PLUGINS=ON",
            "-DBENTCHTOP_BUILD_SDK_SMOKE=OFF",
            "-DBENTCHTOP_BUILD_QDOC=OFF",
        ]
    )
    run_command(["cmake", "--build", str(platform_build), "--parallel", str(jobs)])
    run_command(["cmake", "--install", str(platform_build)])
    if not config.is_file():
        log(f"BentchtopPlatform install failed: missing {config}")
        sys.exit(1)


def ensure_bentchtop_packages(*, build_type: str, jobs: int, force: bool = False) -> tuple[Path, Path]:
    """Install or reuse L0/L1 prefixes; update os.environ for downstream CMake."""
    if not use_bentchtop_packages():
        log("MS_EC_USE_BENTCHTOP_PACKAGES=OFF — skipping L0/L1 package ensure")
        platform_dir = resolve_platform_dir()
        return default_core_prefix(platform_dir), default_platform_prefix(platform_dir)

    qt6 = find_qt6_cmake_path()
    if qt6 is None:
        log("Qt6 not found; set QT6_CMAKE_DIR or CMAKE_PREFIX_PATH")
        sys.exit(1)
    log(f"Using Qt6 from {qt6}")

    platform_dir = resolve_platform_dir()
    core_dir = resolve_core_dir()
    core_prefix = default_core_prefix(platform_dir)
    platform_prefix = default_platform_prefix(platform_dir)

    ensure_core_package(
        core_dir,
        core_prefix,
        build_type=build_type,
        qt6_cmake=qt6,
        jobs=jobs,
        force=force,
    )
    ensure_platform_package(
        platform_dir,
        core_dir,
        platform_prefix,
        core_prefix=core_prefix,
        build_type=build_type,
        qt6_cmake=qt6,
        jobs=jobs,
        force=force,
    )

    os.environ["BENTCHTOP_PREFIX"] = str(platform_prefix)
    os.environ["BENTCHTOP_CORE_PREFIX"] = str(core_prefix)
    return core_prefix, platform_prefix
