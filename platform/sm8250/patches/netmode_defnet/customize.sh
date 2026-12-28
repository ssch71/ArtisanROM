# shellcheck disable=SC2034
SKIPUNZIP=1

# Phones only; gts7l ships its own copy in stock_blobs.
case "$TARGET_CODENAME" in
    x1q|y2q|z3q|c1q|c2q) ;;
    *) return 0 ;;
esac

ADD_TO_WORK_DIR "$MODPATH" "system" "system/etc/init/minsos-radio-defnet.rc" 0 0 644 "u:object_r:system_file:s0"
