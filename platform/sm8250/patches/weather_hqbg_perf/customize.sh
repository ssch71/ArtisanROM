# shellcheck disable=SC2034
SKIPUNZIP=1

# Galaxy Store Samsung Weather prebuilt (split under 50 MB for GitHub).
DELETE_FROM_WORK_DIR "system" "system/app/SamsungWeather"
ADD_TO_WORK_DIR "samsungweather" "system" "system/app/SamsungWeather/SamsungWeather.apk" \
    0 0 644 "u:object_r:system_file:s0" || return 1
SET_METADATA "system" "system/app/SamsungWeather" 0 0 755 "u:object_r:system_file:s0"

# Samsung Weather averages cpuinfo_max_freq over all cores and treats anything
# below 2200 MHz as LOWEST, which swaps the animated character for a static image.
# SD865 averages 2164 MHz (865+: ~2195 MHz), so force PERFORMANCE_CLASS_HIGH.
# The dex index changes between Weather versions, so look the smali up.
DECODE_APK "system" "system/app/SamsungWeather/SamsungWeather.apk" || return 1
WEATHER_PERF_SMALI="$(cd "$APKTOOL_DIR/system/app/SamsungWeather/SamsungWeather.apk" && \
    find . -path "*/feature/detail/usecase/GetDevicePerformanceImpl.smali" | sed "s|^\./||" | head -n 1)"
[ "$WEATHER_PERF_SMALI" ] || ABORT "GetDevicePerformanceImpl.smali not found in SamsungWeather" || return 1
SMALI_PATCH "system" "system/app/SamsungWeather/SamsungWeather.apk" \
    "$WEATHER_PERF_SMALI" "return" "classifyCPU()I" "1" || return 1
unset WEATHER_PERF_SMALI
