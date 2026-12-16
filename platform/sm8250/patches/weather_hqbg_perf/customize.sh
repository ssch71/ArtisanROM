# shellcheck disable=SC2034
SKIPUNZIP=1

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
