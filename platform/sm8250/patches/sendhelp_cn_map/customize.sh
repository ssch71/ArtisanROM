# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# From MinsOS 7ba4b949f (I-271). Only the China path of the app reads this string.
[ -f "$WORK_DIR/system/system/priv-app/SendHelpMessage/SendHelpMessage.apk" ] || return 0
DECODE_APK "system" "system/priv-app/SendHelpMessage/SendHelpMessage.apk" || return 1
_F="$(grep -rlxF --include="*.smali" '    const-string v0, "AMAP_MO_HOST"' "$APKTOOL_DIR/system/priv-app/SendHelpMessage/SendHelpMessage.apk" || true)"
if [ "$(grep -c . <<< "$_F")" = 1 ] && [ "$(grep -cxF '    const-string v0, "AMAP_MO_HOST"' "$_F")" = 1 ] && \
        grep -qF '"com.samsung.android.messaging.extension.chn"' "$_F"; then
    LOG "- Patching $(basename "$_F")"
    sed -i 's|^    const-string v0, "AMAP_MO_HOST"$|    const-string v0, "http://mo.amap.com"|' "$_F"
else
    LOGW "Emergency sharing map host not found, leaving SendHelpMessage.apk as is"
fi
unset _F
