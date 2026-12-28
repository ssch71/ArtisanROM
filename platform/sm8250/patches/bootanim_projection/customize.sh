# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

# The Samsung bootanimation reads "<W>X<H>:..." from /sys/class/lcd/panel/vrr_state and uses it
# as the display projection ("pre Width x Height" in its log). The S20 panel driver reports the
# user FHD+/HD+ size there, but the legacy HWC has no boot display mode and always starts at
# 1440x3200, so the logo was drawn scaled and shifted. Skip vrr_state; the binary then falls back
# to the active display mode, the same path it takes when the node cannot be opened.
_BIN="$WORK_DIR/system/system/bin/bootanimation"
[ -f "$_BIN" ] || { LOGW "No /system/bin/bootanimation, skipping"; return 0; }

LOG "- Projecting the boot animation from the active display mode"
_RET=0
python3 "$MODPATH/patch_bootanim.py" "$_BIN" || _RET=$?
if [ "$_RET" = 2 ]; then
    ABORT "bootanimation no longer matches the vrr_state projection patch"
    return 1
elif [ "$_RET" != 0 ]; then
    return 1
fi
unset _BIN _RET
