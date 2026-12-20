# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

# The SM-N9860 fix (target/c2q/patches/dualsim_n9860, MinsOS dcb710f81, I-237) for the SM-N9810 Note20 5G.
# c1q runs the Korean single-SIM vendor (SM-N981N). On the N9860 the cause was measured: the Korean libsec-ril.so has
# one Region slot and no bounds check, so slot 2 makes rild crash. The stock N9810 library has two slots as well.
# The N9810 itself is not measured. The files are the N9810 ones; its libsec-ril.so differs from the N9860 one.

LOG_STEP_IN "- Second SIM on the SM-N9810"

_H="$SRC_DIR/prebuilts/samsung/n9810tgy/vendor"
for _F in bin/secril_config_svc bin/hw/rild lib64/libsec-ril.so lib64/libril_sem.so; do
    [ -f "$_H/$_F" ] || { ABORT "Missing prebuilts/samsung/n9810tgy/vendor/$_F"; return 1; }
done
# The root cause: the library we ship must have the two-slot Region table.
_Z="$(readelf -Ws --wide "$_H/lib64/libsec-ril.so" | awk '$8 == "_ZN6Region9mInstanceE" { print $3; exit }')"
[ "${_Z:-0}" -ge 16 ] \
    || { ABORT "[$TARGET_CODENAME] SM-N9810 libsec-ril.so has Region::mInstance size '$_Z' (want 16 or more, two slots)"; return 1; }

# The shared vendor manifest already declares the second radio slot.
bash "$SRC_DIR/platform/sm8250/overseas/vendor_manifest.sh" radio \
    "$WORK_DIR/vendor/etc/vintf/manifest.xml" || return 1

# The N9810 config service under its own name, next to the Korean one.
_T="$(mktemp -d)"
mkdir -p "$_T/vendor/bin" "$_T/vendor/minsos/ril_n9810"
cp -a "$_H/bin/secril_config_svc" "$_T/vendor/bin/secril_config_svc_ds" || return 1
ADD_TO_WORK_DIR "$_T" "vendor" "bin/secril_config_svc_ds" 0 2000 755 "u:object_r:vendor_secril_config_svc_exec:s0" || return 1

# sim_config moves from rilcommon's "on fs" to minsos_dualsim_n9810.rc.
_R="$WORK_DIR/vendor/etc/init/init.vendor.rilcommon.rc"
[ "$(grep -c '^    exec_start sim_config$' "$_R")" = 1 ] \
    || { ABORT "[$TARGET_CODENAME] rilcommon.rc does not start sim_config exactly once"; return 1; }
sed -i '/^on fs$/{N;/\n    exec_start sim_config$/d}' "$_R"
if grep -q 'exec_start sim_config' "$_R" || ! grep -q '^service sim_config /vendor/bin/secril_config_svc SimConfig$' "$_R"; then
    ABORT "[$TARGET_CODENAME] rilcommon.rc still starts sim_config, or lost its definition"
    return 1
fi
ADD_TO_WORK_DIR "$MODPATH/files" "vendor" "etc/init/minsos_dualsim_n9810.rc" 0 0 644 "u:object_r:vendor_configs_file:s0" || return 1

# The N9810 radio trio next to the Korean one; the rc binds it over on the N9810 only. vendor_file_contexts has no
# catch-all, so the two folders are listed before ADD_TO_WORK_DIR adds them with an empty label.
for _E in vendor/minsos vendor/minsos/ril_n9810; do
    grep -q "^$_E " "$WORK_DIR/configs/fs_config-vendor" \
        || echo "$_E 0 2000 755 capabilities=0x0" >> "$WORK_DIR/configs/fs_config-vendor"
    grep -q "^/$_E " "$WORK_DIR/configs/file_context-vendor" \
        || echo "/$_E u:object_r:vendor_file:s0" >> "$WORK_DIR/configs/file_context-vendor"
done
cp -a "$_H/bin/hw/rild" "$_H/lib64/libsec-ril.so" "$_H/lib64/libril_sem.so" "$_T/vendor/minsos/ril_n9810/" || return 1
# A bind mount shows the source inode, so rild keeps rild_exec for init's switch into the rild domain.
ADD_TO_WORK_DIR "$_T" "vendor" "minsos/ril_n9810/rild" 0 2000 755 "u:object_r:rild_exec:s0" || return 1
ADD_TO_WORK_DIR "$_T" "vendor" "minsos/ril_n9810/libsec-ril.so" 0 0 644 "u:object_r:vendor_file:s0" || return 1
ADD_TO_WORK_DIR "$_T" "vendor" "minsos/ril_n9810/libril_sem.so" 0 0 644 "u:object_r:vendor_file:s0" || return 1
grep -qE '^/vendor/minsos[^ ]* *$' "$WORK_DIR/configs/file_context-vendor" \
    && { ABORT "[$TARGET_CODENAME] a /vendor/minsos entry has no label in file_context-vendor"; return 1; }
rm -rf "$_T"

# init may mount on vendor directories only; the three binds are on files.
_C="$WORK_DIR/vendor/etc/selinux/vendor_sepolicy.cil"
[ "$(grep -c '^(allow init_30_0 rild_exec (file (read getattr map execute open)))$' "$_C")" = 1 ] \
    || { ABORT "[$TARGET_CODENAME] vendor_sepolicy.cil no longer has init's rild_exec rule; re-check the names"; return 1; }
LOG "- Patching /vendor/etc/selinux/vendor_sepolicy.cil"
printf '%s\n' "(allow init_30_0 rild_exec (file (mounton)))" \
    "(allow init_30_0 vendor_file_30_0 (file (mounton)))" >> "$_C" || return 1
unset _H _F _Z _T _R _E _C
LOG_STEP_OUT
