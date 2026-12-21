# Add Polarr libs
ADD_TO_WORK_DIR "a73xqxx" "system" "system/etc/public.libraries-polarr.txt" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "a73xqxx" "system" "system/lib64/libBestComposition.polarr.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "a73xqxx" "system" "system/lib64/libFeature.polarr.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "a73xqxx" "system" "system/lib64/libPolarrSnap.polarr.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "a73xqxx" "system" "system/lib64/libTracking.polarr.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "a73xqxx" "system" "system/lib64/libYuv.polarr.so" 0 0 644 "u:object_r:system_lib_file:s0"

# Add camera libs
# Not every SM8250 stock firmware ships these (the Tab S7 has no libhigh_res or
# libsuperresolution), so only take the ones the target firmware actually has.
# Must return 0 when skipping: apply_modules.sh sources this under set -e.
TARGET_FW_SYSTEM="$FW_DIR/$(cut -d "/" -f 1 <<< "$TARGET_FIRMWARE")_$(cut -d "/" -f 2 <<< "$TARGET_FIRMWARE")/system"
ADD_TARGET_CAMERA_LIB()
{
    local LIB="$1"
    local PUBLIC_LIST="$2"

    if [ ! -f "$TARGET_FW_SYSTEM/$LIB" ]; then
        LOGW "$LIB is not in the target firmware, skipping"
        return 0
    fi
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "$LIB" 0 0 644 "u:object_r:system_lib_file:s0"
    if [ "$PUBLIC_LIST" ]; then
        EVAL "echo \"$(basename "$LIB")\" >> \"$WORK_DIR/system/system/etc/$PUBLIC_LIST\""
    fi
}
ADD_TARGET_CAMERA_LIB "system/lib64/libhigh_dynamic_range.arcsoft.so"
ADD_TARGET_CAMERA_LIB "system/lib64/libhigh_res.arcsoft.so" "public.libraries-arcsoft.txt"
ADD_TARGET_CAMERA_LIB "system/lib64/libhumantracking.arcsoft.so"
ADD_TARGET_CAMERA_LIB "system/lib64/libhumantracking_util.camera.samsung.so"
ADD_TARGET_CAMERA_LIB "system/lib64/liblow_light_hdr.arcsoft.so"
ADD_TO_WORK_DIR "a73xqxx" "system" "system/lib64/libsecimaging_pdk.camera.samsung.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TARGET_CAMERA_LIB "system/lib64/libsuperresolution.arcsoft.so" "public.libraries-arcsoft.txt"
ADD_TARGET_CAMERA_LIB "system/lib64/libsuperresolution_wrapper_v2.camera.samsung.so" "public.libraries-camera.samsung.txt"
ADD_TARGET_CAMERA_LIB "system/lib64/libveengine.arcsoft.so"
# Food mode loads this library, take it from the stock firmware (MinsOS I-263)
ADD_TARGET_CAMERA_LIB "system/lib64/libFoodDetector.camera.samsung.so"
if [ -f "$WORK_DIR/system/system/lib64/libFoodDetector.camera.samsung.so" ] && \
        ! grep -qxF "libFoodDetector.camera.samsung.so" "$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt"; then
    EVAL "echo \"libFoodDetector.camera.samsung.so\" >> \"$WORK_DIR/system/system/etc/public.libraries-camera.samsung.txt\""
fi
unset -f ADD_TARGET_CAMERA_LIB
unset TARGET_FW_SYSTEM

BLOBS_LIST="
system/lib64/libhigh_dynamic_range.arcsoft.so
system/lib64/liblow_light_hdr.arcsoft.so
system/lib64/libhigh_res.arcsoft.so
system/lib64/libsnap_aidl.snap.samsung.so
system/lib64/libsuperresolution.arcsoft.so
system/lib64/libsuperresolution_raw.arcsoft.so
system/lib64/libsuperresolution_wrapper_v2.camera.samsung.so
system/lib64/libsuperresolutionraw_wrapper_v2.camera.samsung.so
system/lib64/libMultiFrameProcessing30.camera.samsung.so
system/lib64/libMultiFrameProcessing30.snapwrapper.camera.samsung.so
system/lib64/libMultiFrameProcessing30Tuning.camera.samsung.so
"
for blob in $BLOBS_LIST
do
    ADD_TO_WORK_DIR "p3qxxx" "system" "$blob" 0 0 644 "u:object_r:system_lib_file:s0"
done


# Pro mode EV Fix
LOG_STEP_IN "- Adding camera PRO mode EV-fix"
ADD_TO_WORK_DIR "r9qxxx" "vendor" \
    "lib64/X12QS_libTsAe.so" 0 0 644 "u:object_r:vendor_file:s0"
LOG_STEP_OUT

# HDR10+ encoder bypass, HEVC temporal SVC and vendor bufferqueue timestamp fixes.
# From AstroByteX-Code/UN1CA-SM8250 (Mian Hamza): fb943f3, 73f432a, cd5faed.
LOG_STEP_IN "- Removing HDR10+ check"

if [ -f "$WORK_DIR/system/system/lib/libstagefright.so" ]; then
    if xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | grep -q "dbf8002043f2685004990844824240f0a583"; then
        # ARM32 S918B base: skip the conditional branch into ACodec's HDR10+ abort path.
        HEX_PATCH "$WORK_DIR/system/system/lib/libstagefright.so" \
            "dbf8002043f2685004990844824240f0a583" \
            "dbf8002043f2685004990844824200bf00bf"
    elif xxd -p -c 0 "$WORK_DIR/system/system/lib/libstagefright.so" | grep -q "dbf8002043f2685004990844824200bf00bf"; then
        LOG "- 32-bit HDR10+ abort check already patched"
    else
        LOG "- No known 32-bit HDR10+ abort check found in libstagefright.so"
    fi
fi

if [ -f "$WORK_DIR/system/system/lib64/libstagefright.so" ]; then
    if xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "010140f9c8f5059440470034"; then
        # Android 17 / One UI 9.0 (S928B QSSI base): bypass HEVC HDR10+ abort in ACodec::setupVideoEncoder
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "010140f9c8f5059440470034" \
            "010140f91f2003d51f2003d5"
    elif xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "010140f9cc9f059480480034"; then
        # Android 16 (S928U1 / One UI 8.5 QSSI base): bypass HEVC HDR10+ abort in ACodec::setupVideoEncoder
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "010140f9cc9f059480480034" \
            "010140f91f2003d51f2003d5"
    elif xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "010140f97069059420510034"; then
        # Legacy / pa3qzcx HDR10+ check removal (SDK < 36)
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "010140f97069059420510034" \
            "010140f91f2003d51f2003d5"
    elif xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "70690594205100347a9a40f9"; then
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "70690594205100347a9a40f9" \
            "706905941f2003d57a9a40f9"
    elif xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "864d0594604d00347a9a40f9"; then
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "864d0594604d00347a9a40f9" \
            "864d05941f2003d57a9a40f9"
    else
        LOG "- No known HDR10+ abort check found in libstagefright.so (or already patched)"
    fi

    # Android 16: MediaCodecSource::suspendRecording(bool) fix
    if xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "810240f97ef9019421f5ffd021481091e00314aa2200805225fd0194"; then
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "810240f97ef9019421f5ffd021481091e00314aa2200805225fd0194" \
            "810240f97ef9019421f5ffd021481091e00314aa0200805225fd0194"
    fi

    # Android 17 / One UI 9.0: disable temporal SVC for HEVC encoder
    if xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "3f2f0071600000543f1f007141060054"; then
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "3f2f0071600000543f1f007141060054" \
            "3f2f00711f2003d53f1f007141060054"
    # Android 16: disable temporal SVC for HEVC encoder
    elif xxd -p -c 0 "$WORK_DIR/system/system/lib64/libstagefright.so" | grep -q "e10740b9e22340b9e00313aa44aa059420020034fa03002a"; then
        HEX_PATCH "$WORK_DIR/system/system/lib64/libstagefright.so" \
            "e10740b9e22340b9e00313aa44aa059420020034fa03002a" \
            "e10740b9e22340b9e00313aa44aa059411000014fa03002a"
    fi
fi
LOG_STEP_OUT

# Vendor bufferqueue helper: patch backward-in-time timestamp check
if [ -f "$WORK_DIR/vendor/lib/libstagefright_bufferqueue_helper_vendor.so" ] && \
        xxd -p -c 0 "$WORK_DIR/vendor/lib/libstagefright_bufferqueue_helper_vendor.so" | grep -q "d7e94601401b71eb060006da"; then
    LOG_STEP_IN "- Patching vendor bufferqueue helper backward timestamp check"
    HEX_PATCH "$WORK_DIR/vendor/lib/libstagefright_bufferqueue_helper_vendor.so" \
        "d7e94601401b71eb060006da" \
        "d7e94601401b71eb060000bf"
    LOG_STEP_OUT
fi
