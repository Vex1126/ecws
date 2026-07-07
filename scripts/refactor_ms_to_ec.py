#!/usr/bin/env python3
"""One-shot Ms QML module namespace -> ec."""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

SKIP_DIRS = {
    ".git",
    "_CPack_Packages",
    "build-mingw65-Release",
    "bentchtop-prefix",
    "third_party",
    "node_modules",
}

TEXT_SUFFIXES = {
    ".cmake",
    ".txt",
    ".cpp",
    ".h",
    ".json",
    ".qml",
    ".md",
    ".ps1",
    ".qs",
    ".xml",
    ".ts",
    ".py",
    ".rc",
    ".in",
}

# Order matters: longer / more specific first.
REPLACEMENTS = [
    (re.compile(r"qrc:/qt/qml/ec/"), "qrc:/qt/qml/ec/"),
    (re.compile(r"prefer :/qt/qml/ec/"), "prefer :/qt/qml/ec/"),
    (re.compile(r"bin/ec/"), "bin/ec/"),
    (re.compile(r"bin\\ec\\"), r"bin\\ec\\"),
    (re.compile(r"/ec/"), "/ec/"),
    (re.compile(r"\\ec\\"), r"\\ec\\"),
    (re.compile(r'"/ec"'), '"/ec"'),
    (re.compile(r"'/ec'"), "'/ec'"),
    (re.compile(r'"/ec"'), '"/ec"'),
    (re.compile(r"\+ \"ec/\""), '+ "ec/"'),
    (re.compile(r'\+ "ec/"'), '+ "ec/"'),
    (re.compile(r'"ec/'), '"ec/'),
    (re.compile(r"'ec/"), "'ec/"),
    (re.compile(r"import Ms\."), "import ec."),
    (re.compile(r"URI Ms\."), "URI ec."),
    (re.compile(r"loadFromModule\(\"Ms\."), 'loadFromModule("ec.'),
    (re.compile(r"QStringLiteral\(\"Ms\."), 'QStringLiteral("ec.'),
    (re.compile(r"QLatin1String\(\"Ms\."), 'QLatin1String("ec.'),
    (re.compile(r"\[Ms\."), "[ec."),
    (re.compile(r"Ms\.\*"), "ec.*"),
    (re.compile(r"ec/<Module>"), "ec/<Module>"),
    (re.compile(r"No module \"Ms\."), 'No module "ec.'),
    (re.compile(r"Module Ms\."), "Module ec."),
    (re.compile(r"Ms\.([A-Z][A-Za-z0-9]+)"), r"ec.\1"),
    (re.compile(r"ec/([A-Z][A-Za-z0-9]+)"), r"ec/\1"),
]

SKIP_LINE_PATTERNS = [
    re.compile(r"Ms\.ini"),
    re.compile(r"MsHost"),
    re.compile(r"StartMs|DelayMs|TimeMs|timestampMs|intervalMs|timeoutMs|BackoffMs|cooldownPeriodMs|maxBackoffMs|startupTimeoutMs|shutdownTimeoutMs|checkIntervalMs|suspectThresholdMs|windowStartMs|kCrashWindowMs|nowMs|elapsedMs|currentMs|lastHeartbeatMs|lastTimestampMs|durationMs|initialDelayMs|maxDelayMs|startupDelayMs|crashBurstStartMs"),
    re.compile(r"Ms::"),
    re.compile(r"Icpms\."),
    re.compile(r"QtWarningMsg|QtMessageHandler|daemonMasterQtMessageHandler|childRunnerQtMessageHandler|g_prevChildQtMsg|g_childQtMsgProcUtf8"),
    re.compile(r"ms-lupdate|ms_zh_CN|MS_TR_"),
    re.compile(r"msApplicationDirUrl"),
]


def should_skip_file(path: Path) -> bool:
    parts = set(path.parts)
    if parts & SKIP_DIRS:
        return True
    if path.suffix.lower() not in TEXT_SUFFIXES:
        return True
    return False


def transform_line(line: str) -> str:
    for pat in SKIP_LINE_PATTERNS:
        if pat.search(line):
            return line
    out = line
    for pattern, repl in REPLACEMENTS:
        out = pattern.sub(repl, out)
    return out


def main() -> int:
    changed_files: list[Path] = []
    for path in ROOT.rglob("*"):
        if not path.is_file() or should_skip_file(path):
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        lines = text.splitlines(keepends=True)
        new_lines = [transform_line(line) for line in lines]
        new_text = "".join(new_lines)
        if new_text != text:
            path.write_text(new_text, encoding="utf-8", newline="")
            changed_files.append(path)
    print(f"Updated {len(changed_files)} files")
    for p in sorted(changed_files):
        print(f"  {p.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
