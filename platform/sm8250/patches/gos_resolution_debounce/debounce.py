#!/usr/bin/env python3
"""gamemanager.jar: post the GOS resolution notification once the display has settled.

GameDisplayListener.handleDisplayStateChange() posts a DisplayNotificationRunnable (an intent with
type 5 to GOS) every time checkIfResolutionChanged() sees new metrics. While the legacy SDM HWC
delays the WQHD+ framebuffer switch for seconds, the metrics flip between the old and new mode;
each notification makes GOS reapply its frame rate overrides, which flips them again, until the
HWC switches. Replace Handler.post(r) with removeCallbacksAndMessages(this) and
postDelayed(r, this, 1500), so only the settled value is sent.
"""
import pathlib
import re
import sys

hits = sorted(pathlib.Path(sys.argv[1]).glob("smali*/com/samsung/android/game/display/GameDisplayListener.smali"))
if len(hits) != 1:
    sys.exit(f"GameDisplayListener.smali: {len(hits)} matches")
path = hits[0]
text = path.read_text()
if "UN1CA: debounce" in text:
    sys.exit(0)

m = re.search(r"\.method (?:private |public )?(?:final )?handleDisplayStateChange\(I\)V\n(.*?)\n\.end method", text, re.S)
if not m:
    sys.exit("handleDisplayStateChange(I)V not found")
body = m.group(1)
loc = re.search(r"^\s*\.(locals|registers) (\d+)$", body, re.M)
if not loc or int(loc.group(2)) - (2 if loc.group(1) == "registers" else 0) < 5:
    sys.exit("handleDisplayStateChange: needs v3/v4 as locals")
post = re.compile(
    r"(DisplayNotificationRunnable;-><init>\(Landroid/content/Context;ZZ\)V\n\n)"
    r"    invoke-virtual \{(v\d+), (v\d+)\}, Landroid/os/Handler;->post\(Ljava/lang/Runnable;\)Z\n")
new_body, n = post.subn(lambda g: (
    g.group(1)
    + "    # UN1CA: debounce the GOS notification until the display mode has settled\n"
    + f"    invoke-virtual {{{g.group(2)}, p0}}, Landroid/os/Handler;->removeCallbacksAndMessages(Ljava/lang/Object;)V\n\n"
    + "    const-wide/16 v3, 0x5dc\n\n"
    + f"    invoke-virtual {{{g.group(2)}, {g.group(3)}, p0, v3, v4}}, "
      "Landroid/os/Handler;->postDelayed(Ljava/lang/Runnable;Ljava/lang/Object;J)Z\n"), body)
if n != 1:
    sys.exit(f"handleDisplayStateChange: Handler.post(DisplayNotificationRunnable) found {n} times")
path.write_text(text[:m.start(1)] + new_body + text[m.end(1):])
