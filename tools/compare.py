"""Compare matching on-demand probe captures from the A/B hardware procedure."""
import argparse
import json
import math
from pathlib import Path
import re

MATCH = {
    "macOS", "Build macOS", "CPU", "GPU PCI", "Graphics nos recibos", "WhateverXe carregado (identificador compartilhado)",
    "AppleIntelTGLCompat carregado", "Lilu carregado", "Modo interno físico", "Modo interno lógico",
    "Frequência reportada (Hz)", "Hardware obrigatório", "Dimensões", "Modo", "Escopo"
}


def report(path):
    if path.stat().st_size > 128 * 1024:
        raise ValueError("report exceeds size bound")
    value = json.loads(path.read_text())
    if value["schema"] != 1 or not isinstance(value["readings"], list):
        raise ValueError("unsupported report schema")
    return value


def measure(a, b):
    def identity(value):
        return sorted((reading["area"], reading["name"], reading["value"])
                      for reading in value["readings"] if reading["name"] in MATCH)

    def metrics(value):
        result = {}
        for reading in value["readings"]:
            name = reading["name"]
            if reading["area"] != "Tempo" or not name.endswith("(ms)"):
                continue
            number = float(reading["value"])
            if name in result or not math.isfinite(number) or number < 0:
                raise ValueError("invalid timing")
            result[name] = number
        return result

    if a["workload"] != b["workload"] or identity(a) != identity(b):
        raise ValueError("mismatched configurations")
    if a["failed"] or b["failed"]:
        return {"failed_a": a["failed"], "failed_b": b["failed"], "timing": {}}
    left, right = metrics(a), metrics(b)
    return {"failed_a": False, "failed_b": False,
            "timing": {name: {"A": left[name], "B": right[name], "delta": right[name] - left[name]}
                       for name in sorted(left.keys() & right.keys())}}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path)
    parser.add_argument("candidate", type=Path)
    options = parser.parse_args()
    names = sorted(path.name for path in options.reference.glob("*.json")
                   if re.fullmatch(r"[a-zA-Z0-9-]+\.json", path.name) and not path.name.startswith("arm-"))
    result = {}
    for name in names:
        left, right = options.reference / name, options.candidate / name
        try:
            result[name] = measure(report(left), report(right))
        except (OSError, ValueError, KeyError, TypeError) as error:
            result[name] = {"invalid": type(error).__name__}
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
