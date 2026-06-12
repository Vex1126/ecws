# -*- coding: utf-8 -*-
"""Generate init.dml seed SQL for remaining 31-6=25 methods from Excel spec."""
from __future__ import annotations

import json
import re
import math
from pathlib import Path
from typing import Any

import openpyxl

ROOT = Path(__file__).resolve().parents[2]
XLSX = ROOT / "doc" / "电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx"
OUT = ROOT / "db" / "init_dml_remaining_25.sql"
META = ROOT / "db" / "tools" / "generated_methods_meta.json"

SKIP_METHODS = {"CV", "LSV", "DPV", "SWV", "NPV", "SCV"}

# Explicit English parameter name -> param_code (align with existing seeds)
PARAM_CODE_MAP: dict[str, str] = {
    "Init E": "init_e",
    "Final E": "final_e",
    "High E": "high_e",
    "Low E": "low_e",
    "Init P/N": "init_pn",
    "Scan Rate": "scan_rate",
    "Sweep Segments": "sweep_segments",
    "Sample Int.": "sample_int",
    "Quiet Time": "quiet_time",
    "Sensitivity": "sensitivity",
    "Auto Sens": "auto_sens",
    "Enable Final E": "enable_final_e",
    "Aux. Signal Rec.": "aux_signal_rec",
    "Incr E": "incr_e",
    "Amplitude": "amplitude",
    "Pulse Width": "pulse_width",
    "Sampling Width": "sample_width",
    "Pulse Period": "pulse_period",
    "Frequency": "frequency",
    "Segments": "segments",
    "Step Period": "step_period",
    "Sample Width": "sample_width",
    "Initial E": "init_e",
    "Hold Time": "hold_time",
    "Run Time": "run_time",
    "Step Time": "step_time",
    "Step Size": "step_size",
    "Num. of Steps": "num_steps",
    "Number of Steps": "num_steps",
    "Anodic Current": "anodic_current",
    "Cathodic Curr.": "cathodic_current",
    "Anodic Time": "anodic_time",
    "Cathodic Time": "cathodic_time",
    "Curr. Switch. Prior.": "curr_switch_prior",
    "1st Pulse Width": "pulse_width_1",
    "2nd Pulse Width": "pulse_width_2",
    "Cleaning E": "cleaning_e",
    "Cleaning E1": "cleaning_e1",
    "Cleaning E2": "cleaning_e2",
    "Cleaning Time": "cleaning_time",
    "Deposition E": "deposition_e",
    "Deposition Time": "deposition_time",
    "Equil. Time": "equil_time",
    "Equilibration Time": "equil_time",
    "Initial Delay": "initial_delay",
    "Data Sampling Period": "data_sampling_period",
    "Bias DC Current": "bias_dc_current",
    "Initial Freq.": "initial_freq",
    "Final Freq.": "final_freq",
    "Freq. Increment": "freq_increment",
    "Points per Decade": "points_per_decade",
    "Avrg (1-999 Hz)": "avrg_low",
    "Avrg (1K-1M Hz)": "avrg_high",
    "Cycles (1e-5-1e-4)": "cycles_1e5_1e4",
    "Cycles (1e-4-1e-3)": "cycles_1e4_1e3",
    "Cycles (1e-3-1e-2)": "cycles_1e3_1e2",
    "Cycles (0.01-0.1)": "cycles_01_1",
    "Cycles (0.1-1 Hz)": "cycles_01_1hz",
    "DC Level": "dc_level",
    "AC Level": "ac_level",
    "Phase": "phase",
    "Harmonic": "harmonic",
    "Harmonic Type": "harmonic_type",
    "Modulation Amplitude": "modulation_amplitude",
    "Modulation Frequency": "modulation_frequency",
    "Flow Rate": "flow_rate",
    "Modulation Period": "modulation_period",
    "Record Time": "record_time",
    "Sampling Period": "sampling_period",
    "I/E Range": "ie_range",
    "E Range": "e_range",
    "I Range": "i_range",
    "Ref. Channel": "ref_channel",
    "Working Channel": "working_channel",
    "Sample Interval": "sample_interval",
    "Potential Gain": "potential_gain",
    "Meas. Mode": "meas_mode",
    "Scales During Run": "scales_during_run",
    "Number of Cycles": "num_cycles",
    "Open Circ. Clean.": "open_circ_clean",
    "Step E": "step_e",
    "Step Time": "step_time",
    "Sweep S.I.": "sweep_sample_int",
    "Step S.I.": "step_sample_int",
    "Start E": "start_e",
    "Peak E": "peak_e",
    "Return E": "return_e",
    "Hold E": "hold_e",
    "Oxd E": "oxd_e",
    "Oxd Time": "oxd_time",
    "Red E": "red_e",
    "Red Time": "red_time",
    "Pulse E1": "pulse_e1",
    "Pulse T1": "pulse_t1",
    "Pulse E2": "pulse_e2",
    "Pulse T2": "pulse_t2",
    "Potential": "potential",
    "Current": "current",
    "Duration": "duration",
    "Time": "time",
    "E Step": "e_step",
    "I Step": "i_step",
    "E1": "e1",
    "E2": "e2",
    "E3": "e3",
    "E4": "e4",
    "E5": "e5",
    "E6": "e6",
    "E7": "e7",
    "E8": "e8",
    "E9": "e9",
    "E10": "e10",
    "T1": "t1",
    "T2": "t2",
    "T3": "t3",
    "T4": "t4",
    "T5": "t5",
    "T6": "t6",
    "T7": "t7",
    "T8": "t8",
    "T9": "t9",
    "T10": "t10",
    "I1": "i1",
    "I2": "i2",
    "I3": "i3",
    "I4": "i4",
    "I5": "i5",
    "I6": "i6",
    "I7": "i7",
    "I8": "i8",
    "I9": "i9",
    "I10": "i10",
    "Scan Init E": "scan_init_e",
    "Scan Final E": "scan_final_e",
    "Scan Incr E": "scan_incr_e",
    "Scan Rate (V/s)": "scan_rate",
    "Step Init E": "step_init_e",
    "Step Final E": "step_final_e",
    "Step Incr E": "step_incr_e",
    "Step Segments": "step_segments",
    "Hold at Init E": "hold_at_init_e",
    "Hold at Final E": "hold_at_final_e",
    "Hold at Step E": "hold_at_step_e",
    "Stripping E": "stripping_e",
    "Stripping Time": "stripping_time",
    "Plating E": "plating_e",
    "Plating Time": "plating_time",
    "Quiet Time (sec)": "quiet_time",
    "Sampling Width (s)": "sample_width",
    "Step Period (s)": "step_period",
    "Init E (V)": "init_e",
    "Final E (V)": "final_e",
    "High E (V)": "high_e",
    "Low E (V)": "low_e",
    "Scan Rate (V/s)": "scan_rate",
    "Sample Int. (V)": "sample_int",
    "Quiet Time (sec)": "quiet_time",
    "Sensitivity (A/V)": "sensitivity",
    "Incr E (V)": "incr_e",
    "Amplitude (V)": "amplitude",
    "Pulse Width (s)": "pulse_width",
    "Pulse Period (s)": "pulse_period",
    "Frequency (Hz)": "frequency",
    "Anodic Current (A)": "anodic_current",
    "Cathodic Curr. (A)": "cathodic_current",
    "Anodic Time (s)": "anodic_time",
    "Cathodic Time (s)": "cathodic_time",
    "Cleaning E (V)": "cleaning_e",
    "Cleaning Time (s)": "cleaning_time",
    "Cleaning E1 (V)": "cleaning_e1",
    "Cleaning E2 (V)": "cleaning_e2",
    "1st Pulse Width (s)": "pulse_width_1",
    "2nd Pulse Width": "pulse_width_2",
    "2nd Pulse Width (s)": "pulse_width_2",
    "Curr. Switch. Prior.": "curr_switch_prior",
    "Bias DC Current": "bias_dc_current",
    "Initial Freq. (Hz)": "initial_freq",
    "Final Freq. (Hz)": "final_freq",
    "Freq. Increment": "freq_increment",
    "Points per Decade": "points_per_decade",
    "DC Level (V)": "dc_level",
    "AC Level (V)": "ac_level",
    "Phase (deg)": "phase",
    "Record Time (s)": "record_time",
    "Sampling Period (s)": "sampling_period",
    "Modulation Amplitude (V)": "modulation_amplitude",
    "Modulation Frequency (Hz)": "modulation_frequency",
    "Flow Rate (mL/min)": "flow_rate",
    "Modulation Period (s)": "modulation_period",
    "Equil. Time (s)": "equil_time",
    "Deposition E (V)": "deposition_e",
    "Deposition Time (s)": "deposition_time",
    "Stripping E (V)": "stripping_e",
    "Stripping Time (s)": "stripping_time",
    "Plating E (V)": "plating_e",
    "Plating Time (s)": "plating_time",
    "Hold Time (s)": "hold_time",
    "Run Time (s)": "run_time",
    "Step Time (s)": "step_time",
    "Step Size (V)": "step_size",
    "Num. of Steps": "num_steps",
    "Number of Steps": "num_steps",
    "Potential (V)": "potential",
    "Current (A)": "current",
    "Electrolysis E (V)": "electrolysis_e",
    "End Current Ratio": "end_current_ratio",
    "Data Stor. Int. (s)": "data_stor_int",
    "Preelec. E (V)": "preelec_e",
    "Preelec. T. (s)": "preelec_t",
    "Time (s)": "time",
    "E Step (V)": "e_step",
    "I Step (A)": "i_step",
    "Data Sampling Period (s)": "data_sampling_period",
    "Initial Delay (s)": "initial_delay",
    "Harmonic Type": "harmonic_type",
    "Harmonic": "harmonic",
    "I/E Range": "ie_range",
    "E Range (V)": "e_range",
    "I Range (A)": "i_range",
    "Ref. Channel": "ref_channel",
    "Working Channel": "working_channel",
    "Scan Init E (V)": "scan_init_e",
    "Scan Final E (V)": "scan_final_e",
    "Scan Incr E (V)": "scan_incr_e",
    "Step Init E (V)": "step_init_e",
    "Step Final E (V)": "step_final_e",
    "Step Incr E (V)": "step_incr_e",
    "Step Segments": "step_segments",
    "Hold at Init E (s)": "hold_at_init_e",
    "Hold at Final E (s)": "hold_at_final_e",
    "Hold at Step E (s)": "hold_at_step_e",
}

UNIT_SUFFIX = {
    "V": "V",
    "V/s": "V/s",
    "A": "A",
    "A/V": "A/V",
    "s": "sec",
    "sec": "sec",
    "Hz": "Hz",
    "deg": "deg",
    "mL/min": "mL/min",
}


def sql_str(v: Any) -> str:
    if v is None:
        return "NULL"
    s = str(v).replace("'", "''")
    return f"'{s}'"


def sql_num(v: Any) -> str:
    if v is None:
        return "NULL"
    if isinstance(v, float) and (math.isinf(v) or math.isnan(v)):
        return "NULL"
    if isinstance(v, float) and v == int(v) and abs(v) < 1e15:
        return str(int(v)) if abs(v - int(v)) < 1e-9 else repr(v)
    return repr(float(v)) if isinstance(v, float) else str(v)


def normalize_param_key(name: str) -> str:
    return re.sub(r"\s+", " ", name.strip())


def param_code_from_name(name: str) -> str:
    key = normalize_param_key(name)
    if key in PARAM_CODE_MAP:
        return PARAM_CODE_MAP[key]
    # strip unit in parens
    base = re.sub(r"\s*\([^)]*\)\s*", "", key).strip()
    if base in PARAM_CODE_MAP:
        return PARAM_CODE_MAP[base]
    slug = base.lower()
    slug = slug.replace(".", "")
    slug = re.sub(r"[^a-z0-9]+", "_", slug)
    slug = slug.strip("_")
    return slug or "param_unknown"


def extract_unit(name: str) -> str | None:
    m = re.search(r"\(([^)]+)\)\s*$", name)
    if not m:
        return None
    u = m.group(1).strip()
    if u in ("V", "V/s", "A", "A/V", "s", "sec", "Hz", "deg", "mL/min"):
        return u
    if u == "sec":
        return "sec"
    return u if len(u) <= 12 else None


def parse_range(range_text: str) -> tuple[float | None, float | None, float | None, str]:
    if not range_text:
        return None, None, None, "free"
    raw = str(range_text).replace("\xa0", " ").strip()
    low_raw = raw

    if re.search(r"check|uncheck|勾选|取消", raw, re.I):
        return None, None, None, "enum"
    if re.search(r"pos\.?\s*or\s*neg|正向|反向|positive|negative", raw, re.I):
        return None, None, None, "enum"
    if re.search(r"potential|time|position|电位|时间", raw, re.I) and "/" in raw:
        return None, None, None, "enum"

    # normalize separators
    t = raw.replace("～", "~").replace("—", "-").replace("–", "-")
    t = t.replace(" to ", " - ").replace(" TO ", " - ")

    # pattern a - b
    m = re.match(
        r"^\s*([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)\s*[-~]\s*([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)\s*$",
        t,
    )
    if m:
        lo = float(m.group(1))
        hi = float(m.group(2))
        if lo > hi:
            lo, hi = hi, lo
        step = _guess_step(lo, hi)
        return lo, hi, step, "range"

    # pattern ±a - ±b
    m = re.match(
        r"^\s*[±\+\-]?\s*([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)\s*[-~]\s*[±\+\-]?\s*([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)\s*$",
        t,
    )
    if m:
        lo = -float(m.group(2))
        hi = float(m.group(2))
        step = _guess_step(0, hi)
        return lo, hi, step, "range"

    # pattern 1e-6 - 10000
    parts = re.split(r"\s*[-~]\s*", t)
    if len(parts) == 2:
        try:
            lo = float(parts[0].replace("±", ""))
            hi = float(parts[1].replace("±", ""))
            if lo > hi:
                lo, hi = hi, lo
            return lo, hi, _guess_step(lo, hi), "range"
        except ValueError:
            pass

    return None, None, None, "free"


def _guess_step(lo: float, hi: float) -> float:
    span = abs(hi - lo)
    if span <= 0:
        return 1.0
    if hi <= 1e-8 or lo <= 1e-8:
        return 1e-12
    if span <= 0.1:
        return 0.001
    if span <= 1:
        return 0.01
    if span <= 10:
        return 0.1
    if span <= 100:
        return 1.0
    return round(span / 100, 6) or 1.0


def infer_data_type(name: str, range_text: str, domain: str) -> tuple[str, str]:
    if domain == "enum":
        if re.search(r"check|uncheck|勾选|取消", range_text or "", re.I):
            return "bool", "switch"
        return "enum", "select"
    unit = extract_unit(name)
    if unit == "Hz" and "int" not in name.lower():
        return "decimal", "input"
    if unit in ("V", "V/s", "A", "A/V", "s", "sec", "deg", "mL/min"):
        if unit in ("s", "sec") and "time" in name.lower():
            return "decimal", "input"
        if "segments" in name.lower() or "steps" in name.lower() or "points" in name.lower():
            return "int", "input"
        if "cycles" in name.lower() or "avrg" in name.lower():
            return "decimal", "input"
        return "decimal", "input"
    if domain == "range":
        if re.search(r"segments|steps|points|cycles|avrg", name, re.I):
            return "int", "input"
        return "decimal", "input"
    return "string", "input"


def infer_precision(data_type: str, lo: float | None) -> int | None:
    if data_type == "int":
        return 0
    if data_type == "bool":
        return None
    if lo is not None and abs(lo) < 1e-6:
        return 12
    return 6


def default_value(data_type: str, lo: float | None, hi: float | None, range_text: str) -> str:
    if data_type == "bool":
        return "0"
    if data_type == "enum":
        if re.search(r"pos", range_text or "", re.I):
            return "POS"
        return ""
    if data_type == "int":
        return "1"
    if lo is not None and hi is not None:
        if lo <= 0 <= hi:
            return "0"
        return repr(lo)
    return "0"


def infer_group(param_code: str, en_name: str) -> tuple[str, str]:
    n = en_name.lower()
    if any(k in param_code for k in ("pulse", "amplitude", "frequency", "width", "period")) or "pulse" in n:
        return "pulse", "脉冲参数"
    if any(k in param_code for k in ("scan", "incr", "segment", "sample_int")) or "scan" in n:
        return "scan", "扫描参数"
    if any(k in param_code for k in ("sample_width", "sampling", "data_sampling")):
        return "acquire", "采样参数"
    if param_code in ("sensitivity", "auto_sens", "ie_range", "i_range", "e_range"):
        return "sensitivity", "量程参数"
    if param_code in ("aux_signal_rec", "enable_final_e", "bias_dc_current", "harmonic", "harmonic_type"):
        return "advanced_logic", "高级逻辑"
    if "time" in param_code or "duration" in param_code or "quiet" in param_code:
        return "base", "基础参数"
    return "base", "基础参数"


SECTION_SKIP_RE = [
    re.compile(r"^notes$", re.I),
    re.compile(r"^parameter$", re.I),
    re.compile(r"^(sweep|step|first dpa|second dpa|global)\s*:\s*$", re.I),
    re.compile(r"^seq\.\s", re.I),
    re.compile(r"^step\s*\d+\s*:", re.I),
    re.compile(r"^first\s+dpa\s*:\s*$", re.I),
    re.compile(r"^second\s+dpa\s*:\s*$", re.I),
]


def detect_sheet_layout(ws) -> str:
    header_cn = ws.cell(1, 6).value
    if header_cn and str(header_cn).strip() == "参数":
        return "be"
    return "standard"


def read_row_fields(ws, row: int, layout: str) -> tuple[str, str, str, str, str]:
    en_s = str(ws.cell(row, 1).value or "").strip()
    if layout == "be":
        cn = ws.cell(row, 6).value
        cn_range = ws.cell(row, 7).value
        en_range = ws.cell(row, 3).value
        cn_desc = None
        en_desc = ws.cell(row, 4).value
    else:
        cn = ws.cell(row, 5).value
        cn_range = ws.cell(row, 6).value
        en_range = ws.cell(row, 2).value
        cn_desc = ws.cell(row, 7).value
        en_desc = ws.cell(row, 3).value
    cn_name = str(cn).strip() if cn else en_s
    range_text = str(cn_range or en_range or "").strip()
    cn_desc_s = str(cn_desc or en_desc or "").strip()
    en_desc_s = str(en_desc or "").strip()
    return en_s, cn_name, range_text, cn_desc_s, en_desc_s


def is_table_header_row(en_s: str, cn_name: str, range_text: str) -> bool:
    if en_s.lower() == "parameter":
        return True
    if cn_name == "参数" and range_text in ("范围", "Range", "说明", "Description"):
        return True
    return False


def is_section_header(en_s: str, cn_name: str, range_text: str) -> bool:
    if any(p.match(en_s) for p in SECTION_SKIP_RE):
        return True
    if en_s.endswith(":") and not range_text:
        return True
    if not range_text and not re.search(r"\([^)]+\)", en_s):
        if re.match(r"^step\s*\d+\s*:", en_s, re.I):
            return True
        if len(en_s) < 40 and ":" in en_s and not re.search(r"\d", en_s):
            return True
    return False


def section_prefix(section: str, base_code: str) -> str:
    if not section:
        return base_code
    sec = section.lower().replace(" ", "_").replace(":", "")
    if sec in ("sweep", "step"):
        return f"{sec}_{base_code}"
    if sec in ("first_dpa", "second_dpa"):
        return f"{sec}_{base_code}"
    if sec.startswith("step"):
        # step1_start -> step1_start_e
        return f"{sec}_{base_code}"
    return f"{sec}_{base_code}"


def parse_sheet(ws) -> dict:
    params = []
    notes = []
    section = ""
    seen_codes: dict[str, int] = {}
    layout = detect_sheet_layout(ws)
    note_cn_col = 6 if layout == "be" else 5

    for r in range(2, ws.max_row + 1):
        en = ws.cell(r, 1).value
        cn_peek = ws.cell(r, note_cn_col).value
        if not en and not cn_peek:
            section = ""
            continue
        if not en:
            continue
        en_s = str(en).strip()
        if en_s.lower() == "notes":
            for nr in range(r + 1, ws.max_row + 1):
                en_note = ws.cell(nr, 1).value
                cn_note = ws.cell(nr, note_cn_col).value
                if en_note:
                    notes.append({"en": str(en_note).strip(), "cn": str(cn_note).strip() if cn_note else ""})
            break
        en_s, cn_name, range_text, cn_desc, en_desc = read_row_fields(ws, r, layout)
        if is_table_header_row(en_s, cn_name, range_text):
            continue
        if re.match(r"^seq\.\s", en_s, re.I):
            section = ""
            continue
        step_hdr = re.match(r"^step\s*(\d+)\s*:\s*(.*)$", en_s, re.I)
        if step_hdr:
            slug = re.sub(r"[^a-z0-9]+", "_", step_hdr.group(2).lower()).strip("_") or "block"
            section = f"step{step_hdr.group(1)}_{slug}"
            continue
        if is_section_header(en_s, cn_name, range_text):
            sec_key = re.sub(r"\s+", " ", en_s.lower().rstrip(":"))
            if sec_key in ("sweep", "step", "first dpa", "second dpa", "global"):
                section = sec_key.replace(" ", "_")
            continue
        base_code = param_code_from_name(en_s)
        code = section_prefix(section, base_code)
        if code in seen_codes:
            seen_codes[code] += 1
            code = f"{code}_{seen_codes[code]}"
        else:
            seen_codes[code] = 1
        lo, hi, step, domain = parse_range(range_text)
        unit = extract_unit(en_s) or extract_unit(cn_name)
        data_type, component = infer_data_type(en_s, range_text, domain)
        if data_type == "int":
            step = 1
        precision = infer_precision(data_type, lo)
        params.append(
            {
                "param_code": code,
                "param_name_cn": cn_name,
                "param_name_en": re.sub(r"\s*\([^)]*\)\s*", "", en_s).strip(),
                "data_type": data_type,
                "unit": unit,
                "precision_scale": precision,
                "default_component": component,
                "value_domain_type": domain,
                "standard_min": lo,
                "standard_max": hi,
                "standard_step": step,
                "help_text": cn_desc or en_desc,
                "doc_range_raw": range_text,
                "doc_desc_raw": cn_desc or en_desc or cn_name,
                "default_value": default_value(data_type, lo, hi, range_text),
                "ui_component": component if component != "switch" else "switch",
                "group_code": infer_group(code, en_s)[0],
                "group_name": infer_group(code, en_s)[1],
            }
        )
    return {"params": params, "notes": notes}


RULE_PATTERNS = [
    {
        "match": r"Init E and Final E should be at least 0\.01 V apart|初始.?终止电位差|初始终止电位差|初始/终止电位差",
        "rule_code_tpl": "{mc}_init_final_diff_min",
        "rule_name": "初始终止电位差最小校验",
        "expr": '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
        "error": "初始电位与终止电位差值必须大于等于 0.01 V",
        "params": [("init_e", "input"), ("final_e", "input")],
        "requires": {"init_e", "final_e"},
    },
    {
        "match": r"High E and Low E should be at least 0\.01 V apart|上限.?下限电位差|上限/下限电位",
        "rule_code_tpl": "{mc}_high_low_diff_min",
        "rule_name": "上限下限电位差最小校验",
        "expr": '{"and":[{">=":[{"var":"high_e"},{"var":"low_e"}]},{">=":[{"-":[{"var":"high_e"},{"var":"low_e"}]},0.01]}]}',
        "error": "上限电位与下限电位差值必须大于等于 0.01 V",
        "params": [("high_e", "input"), ("low_e", "input")],
        "requires": {"high_e", "low_e"},
    },
    {
        "match": r"maximum potential scan range is 13\.1\s*V|最大电位扫描范围|最大电位扫描范围为13",
        "rule_code_tpl": "{mc}_scan_range_max_13_1",
        "rule_name": "最大扫描范围校验",
        "expr_init_final": '{"<=":[{"abs":[{"-":[{"var":"final_e"},{"var":"init_e"}]}]},13.1]}',
        "expr_high_low": '{"<=":[{"-":[{"var":"high_e"},{"var":"low_e"}]},13.1]}',
        "error": "最大电位扫描范围不能超过 13.1 V",
        "params_init_final": [("init_e", "input"), ("final_e", "input")],
        "params_high_low": [("high_e", "input"), ("low_e", "input")],
        "requires_init_final": {"init_e", "final_e"},
        "requires_high_low": {"high_e", "low_e"},
    },
    {
        "match": r"Sampling Width should be no more than half of Step Period|采样窗宽.*阶跃周期",
        "rule_code_tpl": "{mc}_sample_width_half_step",
        "rule_name": "采样窗宽与阶跃周期约束",
        "rule_type": "compute",
        "expr": '{">":[{"var":"sample_width"},{"*":[{"var":"step_period"},0.5]}]}',
        "warn": "采样窗宽不能大于阶跃周期的一半，系统将自动校准",
        "action": "auto_adjust",
        "action_content": '{"target":"sample_width","formula":"step_period * 0.5"}',
        "params": [("sample_width", "input"), ("step_period", "input")],
        "requires": {"sample_width", "step_period"},
    },
    {
        "match": r"Pulse Width should be no more than half of|Pulse width.*half.*period|脉冲宽度.*周期",
        "rule_code_tpl": "{mc}_pulse_width_half_period",
        "rule_name": "脉冲宽度与周期约束",
        "rule_type": "compute",
        "expr": '{">":[{"var":"pulse_width"},{"*":[{"var":"pulse_period"},0.5]}]}',
        "warn": "脉冲宽度不能大于脉冲周期的一半，系统将自动校准",
        "action": "auto_adjust",
        "action_content": '{"target":"pulse_width","formula":"pulse_period * 0.5"}',
        "params": [("pulse_width", "input"), ("pulse_period", "input")],
        "requires": {"pulse_width", "pulse_period"},
    },
    {
        "match": r"Sampling Width should be no more than half of the Pulse Width|采样窗宽.*脉冲宽度",
        "rule_code_tpl": "{mc}_sample_width_half_pulse",
        "rule_name": "采样窗宽与脉冲宽度约束",
        "rule_type": "compute",
        "expr": '{">":[{"var":"sample_width"},{"*":[{"var":"pulse_width"},0.5]}]}',
        "warn": "采样窗宽不能大于脉冲宽度的一半，系统将自动校准",
        "action": "auto_adjust",
        "action_content": '{"target":"sample_width","formula":"pulse_width * 0.5"}',
        "params": [("sample_width", "input"), ("pulse_width", "input")],
        "requires": {"sample_width", "pulse_width"},
    },
    {
        "match": r"Segments.*1.*1000|扫描段数必须在|segments.*1.*1000",
        "rule_code_tpl": "{mc}_segments_range_check",
        "rule_name": "扫描段数范围校验",
        "expr": '{"and":[{">=":[{"var":"segments"},1]},{"<=":[{"var":"segments"},1000]}]}',
        "error": "扫描段数必须在 1 ~ 1000 范围内",
        "params": [("segments", "input")],
        "requires": {"segments"},
    },
    {
        "match": r"When Auto Sens is enabled.*Sensitivity.*no effect|自动灵敏度启用时手动灵敏度",
        "rule_code_tpl": "{mc}_sensitivity_disable_when_auto",
        "rule_name": "自动灵敏度启用时手动灵敏度禁用",
        "rule_type": "show_enable",
        "trigger": "on_change",
        "expr": '{"if":[{"==":[{"var":"auto_sens"},1]},{"set_disable":["sensitivity"]},{"set_enable":["sensitivity"]}]}',
        "action": "auto_adjust",
        "action_content": '{"target":"sensitivity","effect":"disable_when_auto_sens"}',
        "params": [("auto_sens", "condition"), ("sensitivity", "target")],
        "requires": {"auto_sens", "sensitivity"},
    },
    {
        "match": r"scan rate is below 0\.01 V/s.*Auto Sens|自动灵敏度通常仅在扫描速率",
        "rule_code_tpl": "{mc}_auto_sens_scan_rate_hint",
        "rule_name": "自动灵敏度适用扫描速率提示",
        "rule_type": "warn",
        "expr": '{"and":[{"==":[{"var":"auto_sens"},1]},{">=":[{"var":"scan_rate"},0.01]}]}',
        "warn": "自动灵敏度通常仅在扫描速率小于 0.01 V/s 时有效",
        "action": "warn",
        "params": [("auto_sens", "input"), ("scan_rate", "input")],
        "requires": {"auto_sens", "scan_rate"},
    },
    {
        "match": r"E3 and Final E should be at least 0\.01 V apart",
        "rule_code_tpl": "{mc}_e3_final_diff_min",
        "rule_name": "E3与终止电位差最小校验",
        "expr": '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"e3"}]},0.01]},{">=":[{"-":[{"var":"e3"},{"var":"final_e"}]},0.01]}]}',
        "error": "E3 与终止电位差值必须大于等于 0.01 V",
        "params": [("e3", "input"), ("final_e", "input")],
        "requires": {"e3", "final_e"},
    },
    {
        "match": r"step time is less than 0\.001|duration less than 0\.001 sec|阶跃时间.*0\.001",
        "rule_code_tpl": "{mc}_step_time_min_warn",
        "rule_name": "阶跃时间下限提示",
        "rule_type": "warn",
        "trigger": "on_change",
        "expr": '{"<": [{"var": "step_time"}, 0.001]}',
        "warn": "阶跃时间小于 0.001 秒时该步将被忽略",
        "action": "warn",
        "params": [("step_time", "input")],
        "requires": {"step_time"},
    },
    {
        "match": r"end current ratio is zero, electrolysis will continue forever|终止电流比为零",
        "rule_code_tpl": "{mc}_end_current_ratio_zero_warn",
        "rule_name": "终止电流阈值为零提示",
        "rule_type": "warn",
        "trigger": "on_change",
        "expr": '{"==": [{"var": "end_current_ratio"}, 0]}',
        "warn": "终止电流阈值为 0 时电解将持续进行，需手动停止",
        "action": "warn",
        "params": [("end_current_ratio", "input")],
        "requires": {"end_current_ratio"},
    },
    {
        "match": r"stripping current is set to zero|controlled stripping current is set to zero|溶出电流.*为零",
        "rule_code_tpl": "{mc}_stripping_current_zero_warn",
        "rule_name": "溶出电流为零提示",
        "rule_type": "warn",
        "trigger": "on_change",
        "expr": '{"==": [{"var": "stripping_curr"}, 0]}',
        "warn": "溶出电流为 0 时对电极实际上未连接",
        "action": "warn",
        "params": [("stripping_curr", "input")],
        "requires": {"stripping_curr"},
    },
    {
        "match": r"If the sampling interval is smaller than the actual time required for sampling",
        "rule_code_tpl": "{mc}_sample_interval_auto_adjust_warn",
        "rule_name": "采样间隔自动调整提示",
        "rule_type": "warn",
        "trigger": "on_submit",
        "expr": '{"<": [{"var": "sample_interval"}, 0.001]}',
        "warn": "采样间隔小于测量所需时间时将自动调整",
        "action": "warn",
        "params": [("sample_interval", "input")],
        "requires": {"sample_interval"},
    },
    {
        "match": r"potential difference between Init E, Final E, and Step E should be less than 13\.1",
        "rule_code_tpl": "{mc}_init_step_potential_span_max",
        "rule_name": "初始与阶跃电位跨度校验",
        "expr": '{"<=":[{"abs":[{"-":[{"var":"step_e"},{"var":"init_e"}]}]},13.1]}',
        "error": "初始电位与阶跃电位之差不能超过 13.1 V",
        "params": [("init_e", "input"), ("step_e", "input")],
        "requires": {"init_e", "step_e"},
    },
    {
        "match": r"potential differences between Init E, Final E, and Step E should be less than 13\.1",
        "rule_code_tpl": "{mc}_ssf_potential_span_max",
        "rule_name": "扫描/阶跃电位跨度校验",
        "expr": '{"and":[{"<=":[{"abs":[{"-":[{"var":"sweep_final_e"},{"var":"sweep_init_e"}]}]},13.1]},{"<=":[{"abs":[{"-":[{"var":"step_step_e"},{"var":"sweep_init_e"}]}]},13.1]},{"<=":[{"abs":[{"-":[{"var":"step_step_e"},{"var":"sweep_final_e"}]}]},13.1]}]}',
        "error": "扫描/阶跃相关电位之差均不能超过 13.1 V",
        "params": [
            ("sweep_init_e", "input"),
            ("sweep_final_e", "input"),
            ("step_step_e", "input"),
        ],
        "requires": {"sweep_init_e", "sweep_final_e", "step_step_e"},
    },
    {
        "match": r"difference between its Init E and Final E is less than 0\.01 V",
        "rule_code_tpl": "{mc}_sweep_init_final_diff_min",
        "rule_name": "扫描初始终止电位差最小校验",
        "expr": '{"or":[{">=":[{"-":[{"var":"sweep_final_e"},{"var":"sweep_init_e"}]},0.01]},{">=":[{"-":[{"var":"sweep_init_e"},{"var":"sweep_final_e"}]},0.01]}]}',
        "error": "扫描初始电位与终止电位差值必须大于等于 0.01 V",
        "params": [("sweep_init_e", "input"), ("sweep_final_e", "input")],
        "requires": {"sweep_init_e", "sweep_final_e"},
    },
]

IMPLICIT_RULES = [
    {
        "rule_code_tpl": "{mc}_high_low_limit_diff_min",
        "rule_name": "电位上下限差值最小校验",
        "expr": '{"and":[{">=":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},{">=":[{"-":[{"var":"high_e_limit"},{"var":"low_e_limit"}]},0.01]}]}',
        "error": "电位上限与电位下限差值必须大于等于 0.01 V",
        "params": [("high_e_limit", "input"), ("low_e_limit", "input")],
        "requires": {"high_e_limit", "low_e_limit"},
    },
    {
        "rule_code_tpl": "{mc}_init_final_current_diff_min",
        "rule_name": "初始终止电流差值最小校验",
        "expr": '{"or":[{">=":[{"-":[{"var":"final_current"},{"var":"init_current"}]},1e-9]},{">=":[{"-":[{"var":"init_current"},{"var":"final_current"}]},1e-9]}]}',
        "error": "初始电流与终止电流差值必须大于等于 1e-9 A",
        "params": [("init_current", "input"), ("final_current", "input")],
        "requires": {"init_current", "final_current"},
    },
    {
        "rule_code_tpl": "{mc}_init_final_diff_min",
        "rule_name": "初始终止电位差最小校验",
        "expr": '{"or":[{">=":[{"-":[{"var":"final_e"},{"var":"init_e"}]},0.01]},{">=":[{"-":[{"var":"init_e"},{"var":"final_e"}]},0.01]}]}',
        "error": "初始电位与终止电位差值必须大于等于 0.01 V",
        "params": [("init_e", "input"), ("final_e", "input")],
        "requires": {"init_e", "final_e"},
    },
    {
        "rule_code_tpl": "{mc}_freq_range_order",
        "rule_name": "阻抗频率范围顺序校验",
        "expr": '{">": [{"var": "high_freq"}, {"var": "low_freq"}]}',
        "error": "高频上限必须大于低频下限",
        "params": [("high_freq", "input"), ("low_freq", "input")],
        "requires": {"high_freq", "low_freq"},
    },
]


def _append_rule(
    rules: list[dict],
    seen: set[str],
    method_code: str,
    spec: dict,
    *,
    rule_type: str = "validate",
    trigger: str = "on_submit",
    action: str = "block",
) -> None:
    mc = method_code.lower().replace("-", "_")
    rule_code = spec["rule_code_tpl"].format(mc=mc)
    if rule_code in seen:
        return
    seen.add(rule_code)
    resolved_type = spec.get("rule_type", rule_type)
    rules.append(
        {
            "rule_code": rule_code,
            "rule_name": spec["rule_name"],
            "rule_type": resolved_type,
            "trigger_phase": spec.get("trigger", trigger),
            "expression_content": spec["expr"],
            "error_message": spec.get("error"),
            "warn_message": spec.get("warn"),
            "action_type": spec.get("action", action),
            "action_content": spec.get("action_content"),
            "severity": "warn" if resolved_type == "warn" else "error",
            "source_note": spec.get("warn") or spec.get("error") or spec["rule_name"],
            "rule_params": spec.get("params", []),
        }
    )


def extract_rules(method_code: str, notes: list[dict], param_codes: set[str]) -> list[dict]:
    mc = method_code.lower().replace("-", "_")
    rules = []
    seen = set()
    text_blob = "\n".join(n["en"] + "\n" + n.get("cn", "") for n in notes)

    for pat in RULE_PATTERNS:
        if not re.search(pat["match"], text_blob, re.I | re.S):
            continue
        if "requires" in pat:
            if not pat["requires"].issubset(param_codes):
                continue
            _append_rule(rules, seen, method_code, pat)
        elif "requires_init_final" in pat:
            if pat["requires_init_final"].issubset(param_codes):
                rule_code = pat["rule_code_tpl"].format(mc=mc)
                if rule_code not in seen:
                    seen.add(rule_code)
                    rules.append(
                        {
                            "rule_code": rule_code,
                            "rule_name": pat["rule_name"],
                            "rule_type": "validate",
                            "trigger_phase": "on_submit",
                            "expression_content": pat["expr_init_final"],
                            "error_message": pat["error"],
                            "warn_message": None,
                            "action_type": "block",
                            "action_content": None,
                            "severity": "error",
                            "source_note": pat["error"],
                            "rule_params": pat["params_init_final"],
                        }
                    )
            elif pat["requires_high_low"].issubset(param_codes):
                rule_code = pat["rule_code_tpl"].format(mc=mc)
                if rule_code not in seen:
                    seen.add(rule_code)
                    rules.append(
                        {
                            "rule_code": rule_code,
                            "rule_name": pat["rule_name"],
                            "rule_type": "validate",
                            "trigger_phase": "on_submit",
                            "expression_content": pat["expr_high_low"],
                            "error_message": pat["error"],
                            "warn_message": None,
                            "action_type": "block",
                            "action_content": None,
                            "severity": "error",
                            "source_note": pat["error"],
                            "rule_params": pat["params_high_low"],
                        }
                    )

    for spec in IMPLICIT_RULES:
        if not spec["requires"].issubset(param_codes):
            continue
        _append_rule(rules, seen, method_code, spec)

    return rules


def gen_param_def_block(method_code: str, params: list[dict]) -> str:
    lines = [
        "",
        "-- -----------------------------",
        "-- 1. 参数字典表",
        f"--    {method_code} 参数定义",
        "-- -----------------------------",
    ]
    for p in params:
        lines.append(
            f"""INSERT INTO ec_param_def (
    param_code, param_name_cn, param_name_en, data_type, unit,
    precision_scale, default_component, value_domain_type,
    standard_min, standard_max, standard_step,
    placeholder_text, help_text, remark,
    creator, modifier, is_deleted
) VALUES (
    {sql_str(p['param_code'])},
    {sql_str(p['param_name_cn'])},
    {sql_str(p['param_name_en'])},
    {sql_str(p['data_type'])},
    {sql_str(p['unit'])},
    {sql_num(p['precision_scale'])},
    {sql_str(p['default_component'])},
    {sql_str(p['value_domain_type'])},
    {sql_num(p['standard_min'])},
    {sql_num(p['standard_max'])},
    {sql_num(p['standard_step'])},
    {sql_str('请输入' + p['param_name_cn'].split('(')[0])},
    {sql_str(p['help_text'])},
    {sql_str(method_code + '参数')},
    'system', 'system', 0
)
ON CONFLICT(param_code) DO NOTHING;"""
        )
    return "\n".join(lines)


def gen_method_param_block(method_code: str, params: list[dict]) -> str:
    rows = []
    for i, p in enumerate(params):
        order = (i + 1) * 10
        is_req = 1 if p["data_type"] != "bool" or p["param_code"] in ("init_e", "final_e", "high_e", "low_e") else 0
        is_adv = 1 if p["group_code"] in ("sensitivity", "advanced_logic") or p["param_code"] in ("sensitivity", "auto_sens") else 0
        suffix = sql_str(p["unit"])
        enable_cond = "NULL"
        if p["param_code"] == "sensitivity":
            enable_cond = sql_str('{"field":"auto_sens","op":"==","value":"0"}')
        rows.append(
            "    SELECT "
            + ", ".join(
                [
                    sql_str(p["param_code"]) + " AS param_code",
                    sql_str(p["group_code"]) + " AS group_code",
                    sql_str(p["group_name"]) + " AS group_name",
                    "'basic' AS tab_code",
                    "'基础设置' AS tab_name",
                    str(order) + " AS display_order",
                    str(is_req) + " AS is_required",
                    "1 AS is_visible",
                    "1 AS is_editable",
                    str(is_adv) + " AS is_advanced",
                    ("1" if p["group_code"] == "base" else "0") + " AS is_common",
                    sql_num(p["standard_min"]) + " AS method_min",
                    sql_num(p["standard_max"]) + " AS method_max",
                    sql_num(p["standard_step"]) + " AS method_step",
                    sql_str(p["default_value"]) + " AS default_value_text",
                    sql_str(p["ui_component"]) + " AS ui_component",
                    "'half' AS ui_width",
                    suffix + " AS suffix_text",
                    "NULL AS prefix_text",
                    "NULL AS validate_regex",
                    "NULL AS validate_message",
                    "NULL AS visible_condition",
                    enable_cond + " AS enable_condition",
                    sql_str(p["doc_range_raw"]) + " AS doc_range_raw",
                    sql_str(p["doc_desc_raw"]) + " AS doc_desc_raw",
                    sql_str(method_code + "参数") + " AS remark",
                ]
            )
        )
    union = "\n    UNION ALL\n".join(rows)
    return f"""
-- -----------------------------
-- 2. 方法参数配置表
-- -----------------------------
INSERT INTO ec_method_param (
    method_id, param_def_id,
    group_code, group_name,
    tab_code, tab_name,
    display_order,
    is_required, is_visible, is_editable, is_advanced, is_common,
    method_min, method_max, method_step,
    default_value_text,
    ui_component, ui_width, suffix_text, prefix_text,
    validate_regex, validate_message,
    visible_condition, enable_condition,
    doc_range_raw, doc_desc_raw, remark,
    creator, modifier, is_deleted
)
SELECT
    m.id,
    p.id,
    cfg.group_code,
    cfg.group_name,
    cfg.tab_code,
    cfg.tab_name,
    cfg.display_order,
    cfg.is_required,
    cfg.is_visible,
    cfg.is_editable,
    cfg.is_advanced,
    cfg.is_common,
    cfg.method_min,
    cfg.method_max,
    cfg.method_step,
    cfg.default_value_text,
    cfg.ui_component,
    cfg.ui_width,
    cfg.suffix_text,
    cfg.prefix_text,
    cfg.validate_regex,
    cfg.validate_message,
    cfg.visible_condition,
    cfg.enable_condition,
    cfg.doc_range_raw,
    cfg.doc_desc_raw,
    cfg.remark,
    'system',
    'system',
    0
FROM ec_method m
JOIN ec_param_def p
JOIN (
{union}
) cfg
WHERE m.method_code = {sql_str(method_code)}
  AND p.param_code = cfg.param_code
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_param x
      WHERE x.method_id = m.id AND x.param_def_id = p.id
  );
"""


def gen_notes_block(method_code: str, notes: list[dict]) -> str:
    if not notes:
        return ""
    lines = [
        "",
        "-- -----------------------------",
        "-- 3. 技术说明表",
        "-- -----------------------------",
    ]
    for i, n in enumerate(notes):
        content = n.get("cn") or n.get("en") or ""
        if not content:
            continue
        note_type = "warning" if re.search(r"至少|不能|必须|limited|should be|no more", n.get("en", ""), re.I) else "note"
        if re.search(r"tip|提示|自动|possible|can be", n.get("en", ""), re.I):
            note_type = "tip"
        lines.append(
            f"""INSERT INTO ec_method_note (
    method_id, note_type, note_content, display_order, creator, modifier, is_deleted
)
SELECT id, {sql_str(note_type)}, {sql_str(content)}, {(i+1)*10}, 'system', 'system', 0
FROM ec_method
WHERE method_code = {sql_str(method_code)}
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_note nn
      WHERE nn.method_id = ec_method.id AND nn.note_content = {sql_str(content)}
  );"""
        )
    return "\n".join(lines)


def gen_rules_block(method_code: str, rules: list[dict]) -> str:
    if not rules:
        return ""
    lines = [
        "",
        "-- -----------------------------",
        "-- 4. 方法规则表",
        "-- -----------------------------",
    ]
    for i, r in enumerate(rules):
        sort_no = (i + 1) * 10
        lines.append(
            f"""INSERT INTO ec_method_rule (
    method_id, rule_code, rule_name, rule_type, trigger_phase,
    expression_type, expression_content,
    error_message, warn_message, action_type, action_content,
    severity, source_note, sort_no, status, creator, modifier, is_deleted
)
SELECT
    id,
    {sql_str(r['rule_code'])},
    {sql_str(r['rule_name'])},
    {sql_str(r['rule_type'])},
    {sql_str(r['trigger_phase'])},
    'jsonlogic',
    {sql_str(r['expression_content'])},
    {sql_str(r.get('error_message'))},
    {sql_str(r.get('warn_message'))},
    {sql_str(r.get('action_type'))},
    {sql_str(r.get('action_content'))},
    {sql_str(r.get('severity', 'error'))},
    {sql_str(r.get('source_note'))},
    {sort_no},
    1,
    'system', 'system', 0
FROM ec_method
WHERE method_code = {sql_str(method_code)}
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule rr
      WHERE rr.method_id = ec_method.id AND rr.rule_code = {sql_str(r['rule_code'])}
  );"""
        )
    return "\n".join(lines)


def gen_rule_params_block(method_code: str, rules: list[dict]) -> str:
    if not rules:
        return ""
    rows = []
    for r in rules:
        for pc, role in r.get("rule_params", []):
            rows.append((r["rule_code"], pc, role))
    if not rows:
        return ""
    union = "\n    UNION ALL\n".join(
        f"    SELECT {sql_str(rc)} AS rule_code, {sql_str(pc)} AS param_code, {sql_str(role)} AS param_role"
        for rc, pc, role in rows
    )
    return f"""
-- -----------------------------
-- 5. 规则关联参数
-- -----------------------------
INSERT INTO ec_method_rule_param (rule_id, param_code, param_role, creator, modifier, is_deleted)
SELECT r.id, v.param_code, v.param_role, 'system', 'system', 0
FROM ec_method_rule r
JOIN ec_method m ON r.method_id = m.id
JOIN (
{union}
) v ON r.rule_code = v.rule_code
WHERE m.method_code = {sql_str(method_code)}
  AND NOT EXISTS (
      SELECT 1 FROM ec_method_rule_param rp
      WHERE rp.rule_id = r.id AND rp.param_code = v.param_code AND rp.param_role = v.param_role
  );
"""


def gen_bool_options_block(method_code: str, params: list[dict]) -> str:
    bool_codes = [p["param_code"] for p in params if p["data_type"] == "bool"]
    if not bool_codes:
        return ""
    in_list = ",".join(sql_str(c) for c in bool_codes)
    return f"""
-- -----------------------------
-- 枚举选项（布尔）
-- -----------------------------
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '0', '否', 10, 1, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = {sql_str(method_code)}
  AND pd.param_code IN ({in_list})
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '0'
  );

INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, '1', '是', 20, 0, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
WHERE m.method_code = {sql_str(method_code)}
  AND pd.param_code IN ({in_list})
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o WHERE o.method_param_id = mp.id AND o.option_value = '1'
  );
"""


def gen_enum_options_block(method_code: str, params: list[dict]) -> str:
    blocks = []
    for p in params:
        if p["data_type"] != "enum":
            continue
        rng = p["doc_range_raw"] or ""
        options = []
        if re.search(r"pos", rng, re.I):
            options = [("POS", "正向(POS)", 1), ("NEG", "反向(NEG)", 0)]
        elif re.search(r"potential|time|position|电位|时间", rng, re.I):
            parts = re.split(r"/|、", rng)
            for idx, part in enumerate(parts):
                part = part.strip()
                if part:
                    options.append((part, part, 1 if idx == 0 else 0))
        if not options:
            continue
        vals = ", ".join(sql_str(o[0]) for o in options)
        blocks.append(
            f"""-- enum options for {p['param_code']}
INSERT INTO ec_param_option (
    method_param_id, option_value, option_label, option_order,
    is_default, is_enabled, ext_json, creator, modifier, is_deleted
)
SELECT mp.id, cfg.option_value, cfg.option_label, cfg.option_order, cfg.is_default, 1, NULL, 'system', 'system', 0
FROM ec_method_param mp
JOIN ec_method m ON mp.method_id = m.id
JOIN ec_param_def pd ON mp.param_def_id = pd.id
JOIN (
"""
            + "\n    UNION ALL\n".join(
                f"    SELECT {sql_str(ov)} AS option_value, {sql_str(ol)} AS option_label, {(i+1)*10} AS option_order, {idef} AS is_default"
                for i, (ov, ol, idef) in enumerate(options)
            )
            + f"""
) cfg
WHERE m.method_code = {sql_str(method_code)} AND pd.param_code = {sql_str(p['param_code'])}
  AND NOT EXISTS (
      SELECT 1 FROM ec_param_option o
      WHERE o.method_param_id = mp.id AND o.option_value = cfg.option_value
  );"""
        )
    return "\n".join(blocks)


def main():
    wb = openpyxl.load_workbook(XLSX, data_only=True)
    meta = {}
    chunks = [
        "-- =========================================================",
        "-- 剩余 25 个系统方法参数/规则种子（由 tools/generate_method_seeds.py 生成）",
        "-- 数据来源：doc/电化学工作站技术参数（主要参照辰华）-2026.3.7.xlsx",
        "-- 执行顺序：tables.ddl.sql -> init_method_catalog.sql -> init.dml.sql",
        "-- =========================================================",
        "",
    ]

    for sheet_name in wb.sheetnames:
        m = re.search(r"（([A-Za-z0-9\-]+)）\s*$", sheet_name)
        if not m:
            continue
        method_code = m.group(1)
        if method_code in SKIP_METHODS:
            continue
        ws = wb[sheet_name]
        parsed = parse_sheet(ws)
        params = parsed["params"]
        notes = parsed["notes"]
        param_codes = {p["param_code"] for p in params}
        rules = extract_rules(method_code, notes, param_codes)

        method_title = sheet_name.split("（")[0]
        chunks.append(f"-- =========================================================")
        chunks.append(f"-- 初始化：{method_title}（{method_code}）")
        chunks.append(f"-- =========================================================")
        chunks.append(gen_param_def_block(method_code, params))
        chunks.append(gen_method_param_block(method_code, params))
        chunks.append(gen_bool_options_block(method_code, params))
        chunks.append(gen_enum_options_block(method_code, params))
        chunks.append(gen_notes_block(method_code, notes))
        chunks.append(gen_rules_block(method_code, rules))
        chunks.append(gen_rule_params_block(method_code, rules))

        meta[method_code] = {
            "sheet": sheet_name,
            "param_count": len(params),
            "note_count": len(notes),
            "rule_count": len(rules),
            "params": [p["param_code"] for p in params],
        }

    chunks.extend(
        [
            "",
            "-- =========================================================",
            "-- 同步全部 31 个系统方法 param_count（列表卡片展示用）",
            "-- =========================================================",
            "UPDATE ec_method",
            "SET param_count = (",
            "    SELECT COUNT(*)",
            "    FROM ec_method_param mp",
            "    WHERE mp.method_id = ec_method.id AND mp.is_deleted = 0",
            "),",
            "modifier = 'system'",
            "WHERE method_type = 'system';",
        ]
    )

    OUT.write_text("\n".join(chunks) + "\n", encoding="utf-8")
    META.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Generated {OUT} ({len(meta)} methods)")
    for k, v in sorted(meta.items()):
        print(f"  {k}: params={v['param_count']} notes={v['note_count']} rules={v['rule_count']}")


if __name__ == "__main__":
    main()
