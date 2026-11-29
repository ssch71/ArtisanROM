#!/usr/bin/env python3
"""Make the Samsung bootanimation skip /sys/class/lcd/panel/vrr_state.

After open("/sys/class/lcd/panel/vrr_state") the binary does
    cmn  w0, #1          ; fd == -1 ?
    b.eq <no_vrr_state>  ; log and keep the active display mode as the projection
    add  x1, sp, #0x30   ; read(fd, buf, 0x5c)
    mov  w2, #0x5c
and otherwise parses "<W>X<H>:..." into setDisplayProjection(). Turn the b.eq into an
unconditional b to the same target. Exit 0 if already patched, 2 if the code is not found.
"""
import re
import sys

path = sys.argv[1]
data = bytearray(open(path, "rb").read())
CMN = b"\x1f\x04\x00\x31"
TAIL = b"\xe1\xc3\x00\x91\x82\x0b\x80\x52"
pat = re.compile(re.escape(CMN) + b"(....)" + re.escape(TAIL), re.S)

hits = list(pat.finditer(bytes(data)))
if len(hits) != 1:
    sys.exit(2)
off = hits[0].start(1)
ins = int.from_bytes(data[off:off + 4], "little")
if ins >> 26 == 0b000101:            # already "b <imm26>"
    sys.exit(0)
if (ins & 0xFF00001F) != 0x54000000:  # b.eq <imm19>
    sys.exit(2)
imm19 = (ins >> 5) & 0x7FFFF
if imm19 & 0x40000:
    imm19 -= 1 << 19
new = 0x14000000 | (imm19 & 0x3FFFFFF)
data[off:off + 4] = new.to_bytes(4, "little")
open(path, "wb").write(data)
print(f"patched b.eq -> b at file offset {off:#x}")
