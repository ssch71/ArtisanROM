# Read by scripts/internal/apply_modules.sh before this file is sourced.
# shellcheck disable=SC2034
SKIPUNZIP=1

# Off-mode charging showed only a still battery picture, no percentage.
#
# The stock SM8250 vendor init.qcom.rc defines "service charger /system/bin/charger"
# (class charger) and the donor init.rc runs class_start charger. Stock One UI 5
# has no /system/bin/charger, so that service never started; One UI 9 donors ship
# the AOSP minui charger there. It starts before Samsung's lpm, opens
# /dev/dri/card0 first and keeps DRM master, so every lpm frame fails
# ("lpmui_drm_atomic : [UpdatePlaneFB] Atomic commit failed ret=-13") and the
# screen stays on the AOSP battery icon. Without the binary, lpm draws the
# charging animation and the percentage again, as on stock.
# Found by MinsOS on the S20+ (6aa1b2db8, I-132) and the Tab S7 (d5aa5210f).

LOG_STEP_IN "- Removing the AOSP off-mode charger"
if [ -e "$WORK_DIR/system/system/bin/charger" ]; then
    DELETE_FROM_WORK_DIR "system" "system/bin/charger"
else
    LOG "- The source firmware has no /system/bin/charger"
fi
[ ! -e "$WORK_DIR/system/system/bin/charger" ] \
    || ABORT "/system/bin/charger is still there - it takes the display from lpm in off-mode charging"
! grep -q '^system/bin/charger ' "$WORK_DIR/configs/fs_config-system" \
    || ABORT "fs_config-system still lists system/bin/charger"
[ -e "$WORK_DIR/system/system/bin/lpm" ] \
    || LOGW "- The build has no /system/bin/lpm, off-mode charging will show nothing"
LOG_STEP_OUT
