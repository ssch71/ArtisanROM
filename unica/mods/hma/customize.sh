# shellcheck shell=bash
# 0003 reads SystemServiceManager.mCurrentPhase from another package. Make sure the field is there and public, as a
# wrong guess would only show up on the device as an IllegalAccessError.
DECODE_APK "system" "system/framework/services.jar" || return 1

_F="$(find "$APKTOOL_DIR/system/framework/services.jar" -type f -path "*/com/android/server/SystemServiceManager.smali" -print -quit)"
if [ ! -f "$_F" ] || [ "$(grep -cE '^\.field .*\bmCurrentPhase:I$' "$_F")" != "1" ]; then
    ABORT "SystemServiceManager.mCurrentPhase not found in services.jar"
    return 1
fi

LOG "- Making SystemServiceManager.mCurrentPhase public"
sed -i -E '/^\.field .*\bmCurrentPhase:I$/{s/^\.field ((public|protected|private) )?/.field public /}' "$_F" || return 1
unset _F
