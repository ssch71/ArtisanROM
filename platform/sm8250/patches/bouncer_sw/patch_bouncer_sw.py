#!/usr/bin/env python3
"""SystemUI: A SMALI patch that allows you to recreate bouncers even if only the minimum screen width (sw dp) changes.
Usage: python3 patch_bouncer_sw.py <Decompiled SystemUI folder> 
"""
import pathlib, re, sys

LOG = '"onDensityOrFontScaleChanged - createBouncer"'
IFACE = '.implements Lcom/android/systemui/statusbar/policy/ConfigurationController$ConfigurationListener;'

def die(msg):
    sys.exit("[failure]" + msg)

if len(sys.argv) != 2:
    die("I need a decompiled folder path.")
hits = []
for p in pathlib.Path(sys.argv[1]).rglob("*.smali"):
    text = p.read_text(encoding="utf-8")
    if LOG in text:
        hits.append((p, text))
if len(hits) != 1:
    die(f"The target class should be one, but there are {len(hits)}.")
path, text = hits[0]
lines = [l.strip() for l in text.splitlines()]
if IFACE not in lines:
    die("It is not a ConfigurationListener implementation class.")
name = re.search(r"^\.class .*?(L\S+;)\s*$", text, re.M)
if not name:
    die("I couldn't find the class name.")
cls = name.group(1)
if not re.search(r"^\.method .*\bonDensityOrFontScaleChanged\(\)V\s*$", text, re.M):
    die("onDensityOrFontScaleChanged()VThere is no such thing.")
if re.search(r"^\.method .*\bonSmallestScreenWidthChanged\(\)V\s*$", text, re.M):
    print("[Skip on SmallestScreenWidthChanged already exists. :", path)
    sys.exit(0)
text = text.rstrip("\n") + f"""

.method public onSmallestScreenWidthChanged()V
    .registers 1

    invoke-virtual {{p0}}, {cls}->onDensityOrFontScaleChanged()V

    return-void
.end method
"""
path.write_text(text, encoding="utf-8")
print("[application]", path)
