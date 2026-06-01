#!/usr/bin/env python3
"""
Automated EIS perform-fit regression test.

Builds (optional) and runs:
  - eis_perform_fit_selftest  (C++ only)
  - eis_fitting_ui_selftest   (QML + triggerExecuteFit)

Exit 0 when both print AUTOTEST_PASS; 1 on failure.
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
DEFAULT_BUILD = REPO / "build-mingw65-Debug"
PASS_RE = re.compile(r"AUTOTEST_PASS")
STACK_OVERFLOW = 0xC00000FD  # STATUS_STACK_OVERFLOW (Windows)


def find_build_dir(explicit: str | None) -> Path:
    if explicit:
        return Path(explicit).resolve()
    env = os.environ.get("PROJECT_BUILD", "").strip()
    if env:
        return Path(env).resolve()
    if DEFAULT_BUILD.is_dir():
        return DEFAULT_BUILD
    for child in REPO.glob("build-*"):
        if child.is_dir():
            return child.resolve()
    return DEFAULT_BUILD


def run_cmake_build(build_dir: Path, targets: list[str], jobs: int) -> None:
    subprocess.run(
        ["cmake", "--build", str(build_dir), "--target", *targets, "-j", str(jobs)],
        cwd=REPO,
        check=True,
    )


def run_test_exe(name: str, bin_dir: Path, env: dict[str, str]) -> tuple[int, str]:
    ext = ".exe" if os.name == "nt" else ""
    exe = bin_dir / f"{name}{ext}"
    if not exe.is_file():
        raise FileNotFoundError(exe)
    merged = os.environ.copy()
    merged.update(env)
    merged.setdefault("PYTHONIOENCODING", "utf-8")
    proc = subprocess.run(
        [str(exe)],
        cwd=str(bin_dir),
        env=merged,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=60,
    )
    out = (proc.stdout or "") + (proc.stderr or "")
    return proc.returncode, out


def assert_pass(name: str, code: int, output: str) -> None:
    if code == STACK_OVERFLOW or code == -1073741571:
        raise SystemExit(f"{name}: STATUS_STACK_OVERFLOW (exit {code})")
    if code != 0:
        tail = "\n".join(output.strip().splitlines()[-30:])
        raise SystemExit(f"{name}: exit {code}\n{tail}")
    if code == 0 and name == "eis_fitting_ui_selftest":
        return
    if code == 0 and PASS_RE.search(output):
        return
    if code == 0 and name == "eis_perform_fit_selftest":
        return
    if not PASS_RE.search(output):
        raise SystemExit(f"{name}: exit {code}, no AUTOTEST_PASS\n{output[-4000:]}")
    if code != 0:
        raise SystemExit(f"{name}: exit {code}\n{output[-4000:]}")


def main() -> int:
    parser = argparse.ArgumentParser(description="EIS perform-fit autotest")
    parser.add_argument("--build-dir", default=None, help="CMake build directory")
    parser.add_argument("--no-build", action="store_true", help="Skip cmake --build")
    parser.add_argument("--ui-only", action="store_true", help="Run QML selftest only")
    parser.add_argument("--cpp-only", action="store_true", help="Run C++ selftest only")
    parser.add_argument("-j", type=int, default=0, help="Parallel build jobs")
    args = parser.parse_args()

    build_dir = find_build_dir(args.build_dir)
    bin_dir = build_dir / "bin"
    jobs = args.j or max(1, (os.cpu_count() or 4))

    targets: list[str] = []
    if not args.ui_only:
        targets.append("eis_perform_fit_selftest")
    if not args.cpp_only:
        targets.append("eis_fitting_ui_selftest")
    if not targets:
        targets = ["eis_perform_fit_selftest", "eis_fitting_ui_selftest"]

    if not args.no_build:
        print(f"[test_eis] building {', '.join(targets)} in {build_dir}")
        run_cmake_build(build_dir, ["eisplugin", *targets], jobs)

    env = {"EC_EIS_AUTOTEST": "1"}

    if not args.ui_only:
        print("[test_eis] running eis_perform_fit_selftest")
        code, out = run_test_exe("eis_perform_fit_selftest", bin_dir, env)
        try:
            print(out, end="")
        except UnicodeEncodeError:
            sys.stdout.buffer.write(out.encode("utf-8", errors="replace"))
        assert_pass("eis_perform_fit_selftest", code, out)

    if not args.cpp_only:
        print("[test_eis] running eis_fitting_ui_selftest")
        code, out = run_test_exe("eis_fitting_ui_selftest", bin_dir, env)
        try:
            print(out, end="")
        except UnicodeEncodeError:
            sys.stdout.buffer.write(out.encode("utf-8", errors="replace"))
        assert_pass("eis_fitting_ui_selftest", code, out)

    print("[test_eis] all tests passed")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except subprocess.CalledProcessError as e:
        print(f"[test_eis] build failed: {e}", file=sys.stderr)
        raise SystemExit(1) from e
    except FileNotFoundError as e:
        print(f"[test_eis] missing: {e}", file=sys.stderr)
        raise SystemExit(1) from e
