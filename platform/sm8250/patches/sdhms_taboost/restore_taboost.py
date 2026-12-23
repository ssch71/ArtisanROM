#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Point the SDHMS SM8350 TABoost controller at SM8250.

R8 renames these classes in every SDHMS build, so they are located by content.
Every edit is checked before anything is written.
"""
from pathlib import Path
import re
import sys

OLD, NEW = "SM8350", "SM8250"
NODE = "TABoostController%s_SYSFS"


def die(msg):
    raise SystemExit(f"sdhms_taboost: {msg}")


def chip_field(text, chip):
    """Field that stores the result of comparing the chip name with `chip`."""
    m = re.search(
        rf'const-string (\w+), "{chip}"\n(?:(?!const-string)[^\n]*\n)*?'
        r"\s*invoke-virtual \{\1, \w+\}, Ljava/lang/String;->equalsIgnoreCase"
        r"(?:(?!const-string)[^\n]*\n)*?\s*sput-boolean \w+, (\S+:Z)", text)
    return m and m.group(2)


def main(root):
    files = {p: p.read_text(encoding="utf-8") for d in sorted(root.glob("smali*"))
             for p in d.rglob("*.smali")}
    if not files:
        die(f"no smali in {root}")

    nodes = [p for p, t in files.items() if f'"{NODE % OLD}"' in t]
    chips = [p for p, t in files.items() if f'"{OLD}"' in t]
    if not nodes and not chips and any(f'"{NODE % NEW}"' in t for t in files.values()):
        print("sdhms_taboost: already applied")
        return
    if len(nodes) != 1 or len(chips) != 2:
        die(f"unexpected layout: {len(nodes)} controller(s), {len(chips)} chip check class(es)")

    out = {}
    for p in chips:
        if files[p].count(f'"{OLD}"') != 1:
            die(f"{p.name}: more than one {OLD} check")
        out[p] = files[p].replace(f'"{OLD}"', f'"{NEW}"')
    p = nodes[0]
    out[p] = files[p].replace(f'"{NODE % OLD}"', f'"{NODE % NEW}"')

    # The flag also selects SM8350 thermal behaviour in one place. Drop it there
    # so that SM8250 keeps the path it had before.
    gates = []
    for c in chips:
        old, exynos = chip_field(files[c], OLD), chip_field(files[c], "exynos2100")
        if not old or not exynos:
            die(f"{c.name}: chip fields not found")
        rx = re.compile(
            rf"    sget-boolean (\w+), {re.escape(old)}\n\n    if-nez \1, (:\w+)\n\n"
            rf"(?=    sget-boolean \1, {re.escape(exynos)}\n\n    if-nez \1, \2\n)")
        gates += [(q, rx) for q, t in files.items() for _ in rx.finditer(t)]
    if len(gates) != 1:
        die(f"expected one thermal gate, found {len(gates)}")
    q, rx = gates[0]
    out[q] = rx.sub("", out.get(q, files[q]))

    for p, t in out.items():
        p.write_text(t, encoding="utf-8")
        print(f"sdhms_taboost: patched {p.relative_to(root)}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
