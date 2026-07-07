#!/usr/bin/env python3
"""
EIS fitting + circuit-preview regression (DearEIS-style fitted circuit panel).

Builds (optional) and runs:
  - eis_perform_fit_selftest        — headless performFit
  - eis_fitting_ui_selftest         — fast: stub layout + performFit (EC_EIS_AUTOTEST=1)
  - eis_fitting_ui_selftest         — integration: production circuit path + real fromCdc
                                      (EC_EIS_INTEGRATION_TEST=1, no perform-fit)

Why the fast UI test does NOT catch primary-host crashes:
  - It loads only EisWorkspacePage in a thin exe, not ec.PrimaryUI + full shell stack.
  - EC_EIS_AUTOTEST=1 uses a stub circuit layout (no fromCdc) unless --real-circuit-parser.
  - Use --integration (or both tests by default) to exercise production scheduling.

Does NOT replace manual check: python run.py --force-master → EIS → 拟合 tab.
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
CIRCUIT_OK_RE = re.compile(r"AUTOTEST_CIRCUIT_OK")
INTEGRATION_OK_RE = re.compile(r"AUTOTEST_INTEGRATION_OK")
CIRCUIT_LAYOUT_READY_RE = re.compile(
    r"circuitPreviewLayout ready.*nodes=\s*(\d+)", re.IGNORECASE
)
SYNC_FALLBACK_RE = re.compile(r"circuitPreview fallback C\+\+")
LEGACY_QML_REQUEST_RE = re.compile(r"circuitPreview requestLayout")
STACK_OVERFLOW = 0xC00000FD  # STATUS_STACK_OVERFLOW (Windows)
STACK_OVERFLOW_SIGNED = -1073741571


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


def run_test_exe(
    name: str, bin_dir: Path, env: dict[str, str], timeout_s: int
) -> tuple[int, str]:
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
        timeout=timeout_s,
    )
    out = (proc.stdout or "") + (proc.stderr or "")
    return proc.returncode, out


def is_stack_overflow(code: int) -> bool:
    return code == STACK_OVERFLOW or code == STACK_OVERFLOW_SIGNED


def _check_no_legacy_qml_circuit_request(name: str, output: str) -> None:
    if SYNC_FALLBACK_RE.search(output) or LEGACY_QML_REQUEST_RE.search(output):
        raise SystemExit(
            f"{name}: legacy sync/QML circuit layout request (regression); "
            "expected scheduleFitCircuitLayout + C++ async path only\n"
            f"{output[-2000:]}"
        )


def assert_cpp_selftest(name: str, code: int, output: str) -> None:
    if is_stack_overflow(code):
        raise SystemExit(f"{name}: STATUS_STACK_OVERFLOW (exit {code})")
    if code != 0:
        tail = "\n".join(output.strip().splitlines()[-30:])
        raise SystemExit(f"{name}: exit {code}\n{tail}")
    if not PASS_RE.search(output):
        raise SystemExit(f"{name}: exit {code}, no AUTOTEST_PASS\n{output[-4000:]}")


def assert_ui_selftest(name: str, code: int, output: str, *, stub_ok: bool) -> None:
    if is_stack_overflow(code):
        raise SystemExit(f"{name}: STATUS_STACK_OVERFLOW (exit {code})")
    _check_no_legacy_qml_circuit_request(name, output)
    if re.search(r"AUTOTEST_FAIL", output):
        tail = "\n".join(output.strip().splitlines()[-40:])
        raise SystemExit(f"{name}: AUTOTEST_FAIL in output\n{tail}")
    if code != 0:
        tail = "\n".join(output.strip().splitlines()[-30:])
        raise SystemExit(f"{name}: exit {code}\n{tail}")
    if not PASS_RE.search(output):
        raise SystemExit(f"{name}: exit {code}, no AUTOTEST_PASS\n{output[-4000:]}")
    if not CIRCUIT_OK_RE.search(output):
        raise SystemExit(
            f"{name}: missing AUTOTEST_CIRCUIT_OK (fitted circuit panel not verified)\n"
            f"{output[-4000:]}"
        )
    layout_nodes = [
        int(m.group(1)) for m in CIRCUIT_LAYOUT_READY_RE.finditer(output)
    ]
    if not layout_nodes or max(layout_nodes) < 1:
        raise SystemExit(
            f"{name}: no circuitPreviewLayout ready with nodes>0 in service log\n"
            f"{output[-4000:]}"
        )
    if stub_ok and "circuitPreviewLayout ready (autotest stub)" not in output:
        raise SystemExit(
            f"{name}: expected autotest stub layout log (fast path)\n{output[-2000:]}"
        )
    if not stub_ok and "autotest stub" in output:
        raise SystemExit(f"{name}: unexpected autotest stub in integration run")
    if "scheduleFitCircuitLayout" not in output:
        raise SystemExit(
            f"{name}: missing scheduleFitCircuitLayout (production scheduling)\n"
            f"{output[-2000:]}"
        )


def assert_integration_selftest(name: str, code: int, output: str) -> None:
    if is_stack_overflow(code):
        raise SystemExit(
            f"{name}: STATUS_STACK_OVERFLOW (exit {code}) — "
            "same class of bug as primary-host; fix circuit defer / fromCdc"
        )
    _check_no_legacy_qml_circuit_request(name, output)
    if re.search(r"AUTOTEST_FAIL", output):
        tail = "\n".join(output.strip().splitlines()[-40:])
        raise SystemExit(f"{name}: AUTOTEST_FAIL in output\n{tail}")
    if code != 0:
        tail = "\n".join(output.strip().splitlines()[-30:])
        raise SystemExit(f"{name}: exit {code}\n{tail}")
    if not INTEGRATION_OK_RE.search(output):
        raise SystemExit(
            f"{name}: missing AUTOTEST_INTEGRATION_OK (real fromCdc + fitting tab)\n"
            f"{output[-4000:]}"
        )
    if not PASS_RE.search(output):
        raise SystemExit(f"{name}: missing AUTOTEST_PASS\n{output[-2000:]}")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="EIS perform-fit + circuit-preview autotest"
    )
    parser.add_argument("--build-dir", default=None, help="CMake build directory")
    parser.add_argument("--no-build", action="store_true", help="Skip cmake --build")
    parser.add_argument("--ui-only", action="store_true", help="Run QML selftests only")
    parser.add_argument("--cpp-only", action="store_true", help="Run C++ selftest only")
    parser.add_argument(
        "--fast-only",
        action="store_true",
        help="Skip integration test (stub layout only)",
    )
    parser.add_argument(
        "--integration-only",
        action="store_true",
        help="Run only EC_EIS_INTEGRATION_TEST (production circuit, real fromCdc)",
    )
    parser.add_argument("-j", type=int, default=0, help="Parallel build jobs")
    parser.add_argument(
        "--ui-timeout",
        type=int,
        default=90,
        help="Seconds per eis_fitting_ui_selftest run",
    )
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

    run_fast = not args.cpp_only and not args.integration_only
    run_integration = not args.cpp_only and not args.fast_only

    if not args.ui_only and not args.integration_only:
        print("[test_eis] running eis_perform_fit_selftest")
        code, out = run_test_exe("eis_perform_fit_selftest", bin_dir, {}, timeout_s=30)
        _print_output(out)
        assert_cpp_selftest("eis_perform_fit_selftest", code, out)

    if run_fast:
        print("[test_eis] running eis_fitting_ui_selftest (fast: stub + performFit)")
        env = {"EC_EIS_AUTOTEST": "1"}
        code, out = run_test_exe(
            "eis_fitting_ui_selftest", bin_dir, env, timeout_s=args.ui_timeout
        )
        _print_output(out)
        assert_ui_selftest("eis_fitting_ui_selftest", code, out, stub_ok=True)

    if run_integration:
        print(
            "[test_eis] running eis_fitting_ui_selftest "
            "(integration: production circuit + real fromCdc)"
        )
        env = {"EC_EIS_INTEGRATION_TEST": "1"}
        code, out = run_test_exe(
            "eis_fitting_ui_selftest", bin_dir, env, timeout_s=args.ui_timeout
        )
        _print_output(out)
        assert_integration_selftest("eis_fitting_ui_selftest[integration]", code, out)

    print("[test_eis] all requested tests passed")
    return 0


def _print_output(out: str) -> None:
    try:
        print(out, end="")
    except UnicodeEncodeError:
        sys.stdout.buffer.write(out.encode("utf-8", errors="replace"))


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except subprocess.CalledProcessError as e:
        print(f"[test_eis] build failed: {e}", file=sys.stderr)
        raise SystemExit(1) from e
    except subprocess.TimeoutExpired as e:
        print(f"[test_eis] timeout: {e.cmd}", file=sys.stderr)
        raise SystemExit(1) from e
    except FileNotFoundError as e:
        print(f"[test_eis] missing: {e}", file=sys.stderr)
        raise SystemExit(1) from e
