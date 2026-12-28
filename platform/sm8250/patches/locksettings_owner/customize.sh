# shellcheck shell=bash
# Read by apply_modules.sh before sourcing this file.
# shellcheck disable=SC2034
SKIPUNZIP=1

ADD_TO_WORK_DIR "$MODPATH" "system" "system/etc/init/minsos_locksettings_owner.rc" 0 0 644 "u:object_r:system_file:s0" || return 1
