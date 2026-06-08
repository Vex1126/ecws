#!/usr/bin/env python3
"""JSON stdin/stdout bridge for ec-host EIS circuit editor (pyimpspec)."""
from __future__ import annotations

import json
import math
import sys
from typing import Any, Dict, List


def _is_inf(x: float) -> bool:
    return math.isinf(x)


def _default_frequencies(num_per_decade: int = 10) -> List[float]:
    import numpy as np

    fmax, fmin = 1e6, 1e-3
    decades = math.log10(fmax) - math.log10(fmin)
    n = max(2, int(decades * num_per_decade) + 1)
    return np.logspace(math.log10(fmax), math.log10(fmin), n).tolist()


def _interpolate_freqs(marker_freqs: List[float], num_per_decade: int) -> List[float]:
    import numpy as np

    if len(marker_freqs) < 2:
        return list(marker_freqs)
    f = np.array(sorted(marker_freqs, reverse=True), dtype=float)
    fmin, fmax = float(f.min()), float(f.max())
    if fmin <= 0 or fmax <= 0:
        return list(marker_freqs)
    decades = math.log10(fmax) - math.log10(fmin)
    n = max(len(marker_freqs), int(decades * num_per_decade) + 1)
    return np.logspace(math.log10(fmax), math.log10(fmin), n).tolist()


def cmd_ping(_req: Dict[str, Any]) -> Dict[str, Any]:
    import pyimpspec

    return {"ok": True, "version": getattr(pyimpspec, "PACKAGE_VERSION", "?")}


def cmd_list_elements(_req: Dict[str, Any]) -> Dict[str, Any]:
    from pyimpspec import get_elements

    out: List[Dict[str, str]] = []
    for desc, cls in sorted(get_elements().items(), key=lambda kv: kv[0].lower()):
        try:
            inst = cls()
            symbol = inst.get_symbol()
            name = inst.get_name() if hasattr(inst, "get_name") else desc
        except Exception:
            symbol, name = desc, desc
        out.append(
            {
                "description": desc,
                "symbol": symbol,
                "name": name,
            }
        )
    return {"ok": True, "elements": out}


def _collect_parameters(circuit) -> List[Dict[str, Any]]:
    identifiers = circuit.generate_element_identifiers(running=False)
    params: List[Dict[str, Any]] = []
    for elem in circuit.get_elements(recursive=True):
        ename = circuit.get_element_name(elem, identifiers)
        for key in elem.get_values().keys():
            lower = float(elem.get_lower_limit(key))
            upper = float(elem.get_upper_limit(key))
            params.append(
                {
                    "id": f"{ename}-{key}",
                    "element": ename,
                    "key": key,
                    "label": f"{ename} - {key}",
                    "description": elem.get_value_description(key),
                    "unit": elem.get_unit(key),
                    "value": float(elem.get_value(key)),
                    "default_value": float(elem.get_default_value(key)),
                    "fixed": bool(elem.is_fixed(key)),
                    "lower_limit": lower,
                    "upper_limit": upper,
                    "lower_enabled": not _is_inf(lower) and lower > -1e300,
                    "upper_enabled": not _is_inf(upper) and upper < 1e300,
                }
            )
    return params


def cmd_circuit_parameters(req: Dict[str, Any]) -> Dict[str, Any]:
    from pyimpspec import parse_cdc

    cdc = (req.get("cdc") or "").strip()
    if not cdc:
        return {"ok": False, "error": "CDC is empty"}
    try:
        circuit = parse_cdc(cdc)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}
    return {
        "ok": True,
        "basic_cdc": circuit.to_string(),
        "extended_cdc": circuit.to_string(4),
        "parameters": _collect_parameters(circuit),
    }


def _apply_parameters(circuit, param_overrides: List[Dict[str, Any]]) -> None:
    if not param_overrides:
        return
    lookup: Dict[str, Dict[str, Any]] = {}
    for p in param_overrides:
        lookup[f"{p.get('element', '')}|{p.get('key', '')}"] = p

    identifiers = circuit.generate_element_identifiers(running=False)
    for elem in circuit.get_elements(recursive=True):
        ename = circuit.get_element_name(elem, identifiers)
        for key in elem.get_values().keys():
            item = lookup.get(f"{ename}|{key}")
            if not item:
                continue
            elem.set_values(key, float(item.get("value", elem.get_value(key))))
            if "fixed" in item:
                elem.set_fixed(key, bool(item["fixed"]))
            if item.get("lower_enabled"):
                elem.set_lower_limits(key, float(item.get("lower_limit", elem.get_lower_limit(key))))
            if item.get("upper_enabled"):
                elem.set_upper_limits(key, float(item.get("upper_limit", elem.get_upper_limit(key))))


def cmd_simulate(req: Dict[str, Any]) -> Dict[str, Any]:
    from pyimpspec import parse_cdc
    import numpy as np

    cdc = (req.get("extended_cdc") or req.get("cdc") or "").strip()
    if not cdc:
        return {"ok": False, "error": "CDC is empty"}
    try:
        circuit = parse_cdc(cdc)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}

    _apply_parameters(circuit, req.get("parameters") or [])

    marker = req.get("frequencies") or []
    num_per_decade = int(req.get("num_per_decade") or 10)
    if marker:
        line = _interpolate_freqs(marker, num_per_decade)
    else:
        line = _default_frequencies(num_per_decade)

    try:
        z_line = circuit.get_impedances(np.array(line, dtype=float))
        z_markers = (
            circuit.get_impedances(np.array(marker, dtype=float))
            if marker
            else z_line
        )
    except Exception as exc:
        return {"ok": False, "error": str(exc)}

    def rows(freqs, z):
        out = []
        for i, f in enumerate(freqs):
            re = float(z[i].real)
            im = float(z[i].imag)
            mod = (re * re + im * im) ** 0.5
            phase_deg = math.degrees(math.atan2(im, re))
            out.append(
                {
                    "index": i + 1,
                    "freq": float(f),
                    "re": re,
                    "negIm": -im,
                    "mod": mod,
                    "negPhase": -phase_deg,
                    "hidden": False,
                }
            )
        return out

    return {
        "ok": True,
        "extended_cdc": circuit.to_string(4),
        "marker_rows": rows(marker, z_markers) if marker else [],
        "line_rows": rows(line, z_line),
    }


def _merge_free_values(all_parameters: List[Dict[str, Any]], free_values: List[float]) -> List[Dict[str, Any]]:
    out = [dict(p) for p in all_parameters]
    j = 0
    for p in out:
        if p.get("fixed"):
            continue
        if j >= len(free_values):
            break
        p["value"] = float(free_values[j])
        j += 1
    return out


def cmd_fit_parameter_layout(req: Dict[str, Any]) -> Dict[str, Any]:
    from pyimpspec import parse_cdc

    cdc = (req.get("cdc") or "").strip()
    if not cdc:
        return {"ok": False, "error": "CDC is empty"}
    try:
        circuit = parse_cdc(cdc)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}

    all_params = _collect_parameters(circuit)
    free_params = [p for p in all_params if not p.get("fixed")]
    return {
        "ok": True,
        "basic_cdc": circuit.to_string(),
        "extended_cdc": circuit.to_string(4),
        "parameters": all_params,
        "free_parameters": free_params,
        "num_free": len(free_params),
    }


def cmd_evaluate_impedance(req: Dict[str, Any]) -> Dict[str, Any]:
    from pyimpspec import parse_cdc
    import numpy as np

    cdc = (req.get("extended_cdc") or req.get("cdc") or "").strip()
    if not cdc:
        return {"ok": False, "error": "CDC is empty"}
    try:
        circuit = parse_cdc(cdc)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}

    all_params = req.get("parameters") or []
    free_values = req.get("free_values") or []
    if free_values:
        all_params = _merge_free_values(all_params, free_values)

    _apply_parameters(circuit, all_params)

    freqs = req.get("frequencies") or []
    if not freqs:
        return {"ok": False, "error": "frequencies required"}
    try:
        z = circuit.get_impedances(np.array(freqs, dtype=float))
    except Exception as exc:
        return {"ok": False, "error": str(exc)}

    re = [float(z[i].real) for i in range(len(z))]
    im = [float(z[i].imag) for i in range(len(z))]
    return {
        "ok": True,
        "extended_cdc": circuit.to_string(4),
        "real": re,
        "imaginary": im,
    }


def cmd_package_fit_result(req: Dict[str, Any]) -> Dict[str, Any]:
    from pyimpspec import parse_cdc
    import numpy as np

    cdc = (req.get("extended_cdc") or req.get("cdc") or "").strip()
    if not cdc:
        return {"ok": False, "error": "CDC is empty"}
    try:
        circuit = parse_cdc(cdc)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}

    all_params = req.get("parameters") or []
    free_values = req.get("free_values") or []
    if free_values:
        all_params = _merge_free_values(all_params, free_values)
    _apply_parameters(circuit, all_params)

    freqs = np.array(req.get("frequencies") or [], dtype=float)
    data_re = np.array(req.get("data_real") or [], dtype=float)
    data_im = np.array(req.get("data_imag") or [], dtype=float)
    if len(freqs) == 0:
        return {"ok": False, "error": "frequencies required"}

    z = circuit.get_impedances(freqs)
    model_re = np.real(z)
    model_im = np.imag(z)

    weight = str(req.get("weight") or "modulus").lower()
    chi2 = 0.0
    for i in range(len(freqs)):
        dr = model_re[i] - data_re[i]
        di = model_im[i] - data_im[i]
        if weight in ("proportional",):
            wr = max(data_re[i] ** 2, 1e-24)
            wi = max(data_im[i] ** 2, 1e-24)
        elif weight in ("unity",):
            wr = wi = 1.0
        else:
            wr = max(abs(data_re[i]), 1e-12)
            wi = max(abs(data_im[i]), 1e-12)
        chi2 += (dr * dr) / wr + (di * di) / wi

    ndata = int(len(freqs) * 2)
    nfree = max(1, ndata - int(req.get("num_free") or 1))
    red_chisqr = chi2 / nfree
    pseudo = chi2 / ndata

    parameters_out: Dict[str, Any] = {}
    for p in all_params:
        elem = p.get("element", "")
        key = p.get("key", "")
        if elem not in parameters_out:
            parameters_out[elem] = {}
        parameters_out[elem][key] = {
            "value": p.get("value"),
            "stderr": abs(float(p.get("value", 0))) * 0.01,
            "fixed": p.get("fixed", False),
            "unit": p.get("unit", ""),
        }

    rows = []
    for i, f in enumerate(freqs):
        re = float(model_re[i])
        im = float(model_im[i])
        mod = (re * re + im * im) ** 0.5
        phase_deg = math.degrees(math.atan2(im, re))
        rows.append(
            {
                "index": i + 1,
                "freq": float(f),
                "re": re,
                "negIm": -im,
                "mod": mod,
                "negPhase": -phase_deg,
                "hidden": False,
            }
        )

    return {
        "ok": True,
        "cdc": circuit.to_string(),
        "extended_cdc": circuit.to_string(4),
        "parameters": parameters_out,
        "frequencies": [float(f) for f in freqs],
        "real_impedances": [float(x) for x in model_re],
        "imaginary_impedances": [float(x) for x in model_im],
        "rows": rows,
        "chisqr": chi2,
        "pseudo_chisqr": pseudo,
        "red_chisqr": red_chisqr,
        "ndata": ndata,
        "nfree": nfree,
        "nfev": int(req.get("nfev") or 0),
    }


HANDLERS = {
    "ping": cmd_ping,
    "list_elements": cmd_list_elements,
    "circuit_parameters": cmd_circuit_parameters,
    "simulate": cmd_simulate,
    "fit_parameter_layout": cmd_fit_parameter_layout,
    "evaluate_impedance": cmd_evaluate_impedance,
    "package_fit_result": cmd_package_fit_result,
}


def main() -> int:
    try:
        req = json.load(sys.stdin)
    except json.JSONDecodeError as exc:
        print(json.dumps({"ok": False, "error": f"Invalid JSON: {exc}"}))
        return 1

    cmd = req.get("cmd")
    handler = HANDLERS.get(cmd)
    if not handler:
        print(json.dumps({"ok": False, "error": f"Unknown command: {cmd}"}))
        return 1
    try:
        result = handler(req)
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc)}))
        return 1
    print(json.dumps(result))
    return 0


if __name__ == "__main__":
    sys.exit(main())
