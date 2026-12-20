# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# From MinsOS (I-126). With BACK_CAMERA_RESOLUTION_SUPER_RESOLUTION but no HIGH_RESOLUTION_16BY9/1BY1/FULL_RATIO
# keys, picking the high resolution in one of those ratios saves id -1, and Samsung Camera then throws
# "getResolution : argument is invalid - -1" on every start. Return the default back resolution for -1 instead.
# MinsOS does not add the missing keys because the HAL is not verified with them.
_X="$SRC_DIR/target/$TARGET_CODENAME/camera/camera-feature.xml"
if ! grep -q 'name="BACK_CAMERA_RESOLUTION_SUPER_RESOLUTION"' "$_X" ||
        grep -q 'name="BACK_CAMERA_RESOLUTION_HIGH_RESOLUTION_16BY9"' "$_X"; then
    LOG "- $TARGET_CODENAME does not need the camera resolution guard. Skipping"
    unset _X
    return 0
fi
_DEF="$(sed -n 's/.*name="BACK_CAMERA_PICTURE_DEFAULT_RESOLUTION" value="\([0-9]*x[0-9]*\)".*/\1/p' "$_X")"

DECODE_APK "system" "system/priv-app/SamsungCamera/SamsungCamera.apk" || return 1
_D="$APKTOOL_DIR/system/priv-app/SamsungCamera/SamsungCamera.apk"
_F="$(grep -rlF --include="*.smali" "getResolution : argument is invalid - " "$_D")"

# Names are obfuscated, so the class is found by its message. guard.pl writes nothing unless the code matches.
if [ "$_DEF" ] && [ -f "$_F" ] && grep -qF "\"RESOLUTION_${_DEF^^}\"" "$_F" &&
        perl "$MODPATH/guard.pl" "$_F" "$_DEF" > /dev/null; then
    LOG "- Patching ${_F#"$_D"/}"
else
    LOGW "Camera resolution lookup not recognized, leaving the camera app as is"
fi
unset _X _DEF _D _F
