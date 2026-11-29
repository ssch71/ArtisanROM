# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

# gamemanager's GameDisplayListener tells GOS about every resolution change it sees. While the
# legacy SDM HWC holds back the WQHD+ framebuffer switch, the display metrics flip between the old
# and new mode, and each notification makes GOS reapply its frame rate overrides, which flips them
# again: the UI alternated between both scales for ~10 s after selecting QHD+. Send only the
# settled value, 1.5 s after the last change.
[ -f "$WORK_DIR/system/system/framework/gamemanager.jar" ] || return 0

LOG "- Debouncing GOS resolution change notifications"
DECODE_APK "system" "system/framework/gamemanager.jar" || return 1
python3 "$MODPATH/debounce.py" "$APKTOOL_DIR/system/framework/gamemanager.jar" \
    || { ABORT "gamemanager.jar no longer matches the GOS debounce patch"; return 1; }
