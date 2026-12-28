case "$TARGET_CODENAME" in
    x1q|y2q|z3q|c2q)
        ;;
    *)
        LOG "- Skip because it is a device that does not support resolution changes. "
        return 0
        ;;
esac
# Fix the issue where the PIN pad gets larger because only the resolution changes during booting (the same dpi). 
DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk" || ABORT

LOG "- Adding onSmallestScreenWidthChanged to SystemUI bouncer listener"
EVAL "python3 -I \"$MODPATH/patch_bouncer_sw.py\" \"$APKTOOL_DIR/system_ext/priv-app/SystemUI/SystemUI.apk\"" || ABORT
