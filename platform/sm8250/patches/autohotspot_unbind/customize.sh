# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# From MinsOS 5cda58ac8 (I-229). v0 is const 0 in this branch.
_C="Lcom/samsung/android/server/wifi/ap/mde/SemAutohotspotServiceBind"
_OLD="    iput-boolean v0, p0, $_C;->iSemAutohotspotMcfBinded:Z"
_NEW="    iput-object v0, p0, $_C;->iSemAutohotspotMcfService:Lcom/samsung/android/mcf/autohotspot/ISemAutohotspotMcf;"

DECODE_APK "system" "system/framework/semwifi-service.jar" || return 1
_F="$(find "$APKTOOL_DIR/system/framework/semwifi-service.jar" -type f -path '*/wifi/ap/mde/SemAutohotspotServiceBind?MyHandler.smali' -print -quit)"
if [ "$_F" ] && [ "$(grep -cxF "$_OLD" "$_F")" = 1 ] && ! grep -qxF "$_NEW" "$_F" && \
        [ "$(awk '/^\.method public handleMessage\(/,/^\.end method/' "$_F" | grep -cxF '    const/4 v0, 0x0')" = 1 ]; then
    LOG "- Patching $(basename "$_F")"
    OLD="$_OLD" NEW="$_NEW" perl -0pi -e 's/^\Q$ENV{OLD}\E\n/$ENV{OLD}\n\n$ENV{NEW}\n/m' "$_F" || return 1
else
    LOGW "Auto hotspot unbind code not found, leaving semwifi-service.jar as is"
fi
unset _C _OLD _NEW _F
