# shellcheck shell=bash
# shellcheck disable=SC2034
SKIPUNZIP=1

# The SM8250 HIDL HWC has no boot display mode (dumpsys SurfaceFlinger lists none), so the panel
# always comes up at 1440x3200. DisplayManagerService applied the stored FHD+/HD+ user mode as soon
# as the default display was added, while the boot animation was still drawing its 1440x3200
# surface, and the logo jumped around for the rest of the animation. Defer it for the default
# display until PHASE_BOOT_COMPLETED, which ActivityManagerService only reaches after
# bootAnimationComplete, and apply it once there.

LOG_STEP_IN "- Deferring the user display mode until the boot animation ends"

DECODE_APK "system" "system/framework/services.jar" || return 1
_DIR="$APKTOOL_DIR/system/framework/services.jar"
_SMALI="$(find "$_DIR" -path '*/com/android/server/display/DisplayManagerService.smali' | head -1)"
[ -f "$_SMALI" ] || { ABORT "DisplayManagerService.smali not found in services.jar"; return 1; }

if grep -q ':cond_unica_boot_mode_' "$_SMALI"; then
    LOG "- Already patched"
else
    _TMP="$(mktemp)"
    awk '
        BEGIN { DMS = "Lcom/android/server/display/DisplayManagerService;"; LD = "Lcom/android/server/display/LogicalDisplay;" }
        # 1) configurePreferredDisplayModeLocked: skip the default display until boot completes.
        /^\.method .* configurePreferredDisplayModeLocked\(Lcom\/android\/server\/display\/LogicalDisplay;\)V$/ { in_cfg = 1 }
        in_cfg && /^[[:space:]]*\.(locals|registers) / {
            print
            print ""
            print "    iget v0, p1, " LD "->mDisplayId:I"
            print "    if-nez v0, :cond_unica_boot_mode_apply"
            print "    iget-boolean v0, p0, " DMS "->mBootCompleted:Z"
            print "    if-nez v0, :cond_unica_boot_mode_apply"
            print "    return-void"
            print ""
            print "    :cond_unica_boot_mode_apply"
            in_cfg = 0; cfg++
            next
        }
        # 2) onBootPhase(1000): right after mBootCompleted = true (mSyncRoot held), apply it once.
        /^\.method .* onBootPhase\(I\)V$/ { in_boot = 1 }
        in_boot && /^\.end method/ { in_boot = 0 }
        in_boot && $0 ~ "^[[:space:]]*iput-boolean [vp][0-9]+, p0, " DMS "->mBootCompleted:Z$" {
            print
            print ""
            print "    iget-object v3, p0, " DMS "->mLogicalDisplayMapper:Lcom/android/server/display/LogicalDisplayMapper;"
            print "    const/4 v4, 0x0"
            print "    const/4 v5, 0x1"
            print "    invoke-virtual {v3, v4, v5}, Lcom/android/server/display/LogicalDisplayMapper;->getDisplayLocked(IZ)" LD
            print "    move-result-object v3"
            print "    if-eqz v3, :cond_unica_boot_mode_none"
            print "    invoke-virtual {p0, v3}, " DMS "->configurePreferredDisplayModeLocked(" LD ")V"
            print ""
            print "    :cond_unica_boot_mode_none"
            boot++
            next
        }
        { print }
        END { if (cfg != 1 || boot != 1) { printf "cfg=%d boot=%d\n", cfg, boot > "/dev/stderr"; exit 1 } }
    ' "$_SMALI" > "$_TMP" || { rm -f "$_TMP"; ABORT "DisplayManagerService no longer matches the boot display mode patch"; return 1; }
    cat "$_TMP" > "$_SMALI"
    rm -f "$_TMP"
fi

unset _DIR _SMALI _TMP
LOG_STEP_OUT
