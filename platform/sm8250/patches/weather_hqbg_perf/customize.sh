# shellcheck disable=SC2034
SKIPUNZIP=1

# Samsung Weather averages cpuinfo_max_freq over all cores and treats anything
# below 2200 MHz as LOWEST, which swaps the animated character for a static image.
# SD865 averages 2164 MHz (865+: ~2195 MHz), so force PERFORMANCE_CLASS_HIGH.
SMALI_PATCH "system" "system/app/SamsungWeather/SamsungWeather.apk" \
    "smali_classes4/com/sec/android/daemonapp/feature/detail/usecase/GetDevicePerformanceImpl.smali" "return" \
    "classifyCPU()I" "1" || return 1
