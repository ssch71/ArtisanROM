# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034 # read by apply_modules.sh
SKIPUNZIP=1

_APK="system/priv-app/SamsungDeviceHealthManagerService/SamsungDeviceHealthManagerService.apk"

LOG "- Pointing the SDHMS SM8350 top-app boost controller at SM8250"
DECODE_APK "system" "$_APK" || return 1
python3 "$MODPATH/restore_taboost.py" "$APKTOOL_DIR/$_APK" \
    || LOGW "[$TARGET_CODENAME] SDHMS layout not recognized, Enhanced processing stays inactive"
unset _APK
