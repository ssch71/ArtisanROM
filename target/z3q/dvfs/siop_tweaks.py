#!/usr/bin/env python3
# Copyright (c) 2026 ssch71
# SPDX-License-Identifier: GPL-3.0-or-later
"""z3q SIOP policy: softer GPU throttling and a Light performance profile.

Run by unica/patches/dvfs on the final policy. SDHMS drops the whole policy when
a CPU/GPU value is not a supported level, so only levels the stock policy
already uses are allowed here.
"""
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

# Stock is 380:410:450:470 = -1:441:441:400. SDHMS lifts a level once it is
# cooler than the previous entry, so the first temp is where 587 is released.
GPU_OLD = '<limiter name="GPUFreqMax" step="0" temp="380:410:450:470" value="-1:441:441:400"  />'
GPU_NEW = '<limiter name="GPUFreqMax" step="0" temp="390:410:430:450:470" value="-1:587:525:441:400" />'

# This scenario replaces the default CPU/GPU limits while it is active, so it
# has to carry its own thermal steps, never looser than the default ones.
LIGHT = """    <scenarios>

        <scenario name="DefaultLowHeatMode" tempType="LRP">
            <limiter name="CPUFreqMax" temp="360:390:430:450" value="2169600:1747200:1516800:1305600" />
            <limiter name="GPUFreqMax" temp="360:390:430:450" value="490:441:400:305" />
            <limiter name="BackgroundCpuset" temp="340" gap="20" value="-1:100:200:300" />
        </scenario>
"""


def levels(text, name):
    out = set()
    for e in ET.fromstring(text).iter():
        if name in (e.get("name"), e.get("limiter")) and e.get("value"):
            out |= set(e.get("value").replace(" ", "").split(":"))
    return out


def main(path):
    old = path.read_text(encoding="utf-8")
    if "DefaultLowHeatMode" in old:
        raise SystemExit("siop_tweaks: policy already has DefaultLowHeatMode")
    gpu = re.compile(r"\s+".join(map(re.escape, GPU_OLD.split())))
    if len(gpu.findall(old)) != 1 or old.count("    <scenarios>\n") != 1:
        raise SystemExit("siop_tweaks: policy layout not recognized")
    new = gpu.sub(GPU_NEW, old).replace("    <scenarios>\n", LIGHT)
    for name in ("CPUFreqMax", "GPUFreqMax"):
        extra = levels(new, name) - levels(old, name)
        if extra:
            raise SystemExit(f"siop_tweaks: {name} levels not in stock policy: {sorted(extra)}")
    path.write_text(new, encoding="utf-8")
    print("siop_tweaks: softer GPU throttling and Light profile added")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
