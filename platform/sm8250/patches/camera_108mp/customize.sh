# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# From MinsOS 7ba4b949f and 3205b39b9 (I-189, I-270), found by kltscx on an SM-N9860 (XDA y2q #167/#169).
# For a high resolution size Samsung Camera asks whether the normal back camera already lists it and only moves to
# BACK_HIGH_RESOLUTION when it does not. With the 108MP sensor it is listed, so the app stays on the normal back
# camera. Remove that branch; the front camera check right after it stays. The 64MP phones keep the stock check.
# Names are obfuscated, so the place is found by its instruction sequence, which has to occur exactly once.
case "$TARGET_CODENAME" in
    c2q|z3q) ;;
    *) return 0 ;;
esac

DECODE_APK "system" "system/priv-app/SamsungCamera/SamsungCamera.apk" || return 1
_D="$APKTOOL_DIR/system/priv-app/SamsungCamera/SamsungCamera.apk"
_P='(Ljava/util/List;->contains\(Ljava/lang/Object;\)Z\n\n    move-result (v\d+)\n\n    :goto_\w+\n)    if-nez \2, (:cond_\w+)\n\n(    if-nez v\d+, \3\n\n    sget-object v\d+, L[\w/\$]+;->BACK_HIGH_RESOLUTION:)'
_N=0
_HIT=""
while IFS= read -r _F; do
    _C="$(P="$_P" perl -0777 -ne '$n = () = /$ENV{P}/g; print $n / 4' "$_F")"
    [ "$_C" -gt 0 ] || continue
    _N=$((_N + _C))
    _HIT="$_F"
done < <(grep -rlF --include="*.smali" ";->BACK_HIGH_RESOLUTION:" "$_D")

if [ "$_N" = 1 ]; then
    LOG "- Patching ${_HIT#"$_D"/}"
    P="$_P" perl -0777 -pi -e 's/$ENV{P}/$1$4/' "$_HIT" || return 1
else
    LOGW "108MP camera check found $_N times (want 1), leaving the camera app as is"
fi
unset _D _P _N _HIT _F _C
