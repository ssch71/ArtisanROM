BLOBS_LIST="
lib/android.hardware.audio.common@5.0-util.so
lib/hw/android.hardware.audio.effect@5.0-impl.so
lib/hw/android.hardware.audio@5.0-impl.so
lib64/android.hardware.audio.common@5.0-util.so
lib64/hw/android.hardware.audio.effect@5.0-impl.so
lib64/hw/android.hardware.audio@5.0-impl.so
"
for blob in $BLOBS_LIST
do
    DELETE_FROM_WORK_DIR "vendor" "$blob"
done

LOG_STEP_IN "- Adding stock SoundBooster libs"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib/lib_SoundBooster_ver1050.so" 0 0 644 "u:object_r:system_lib_file:s0"
DELETE_FROM_WORK_DIR "system" "system/lib/lib_SoundBooster_ver1100.so"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib/lib_SoundAlive_play_plus_ver400.so" 0 0 644 "u:object_r:system_lib_file:s0"
DELETE_FROM_WORK_DIR "system" "system/lib/lib_SoundAlive_play_plus_ver800.so"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib/libaudiosaplus_sec_legacy.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib/libsamsungSoundbooster_plus_legacy.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/lib_SoundBooster_ver1050.so" 0 0 644 "u:object_r:system_lib_file:s0"
DELETE_FROM_WORK_DIR "system" "system/lib64/lib_SoundBooster_ver1100.so"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/lib_SoundAlive_play_plus_ver400.so" 0 0 644 "u:object_r:system_lib_file:s0"
DELETE_FROM_WORK_DIR "system" "system/lib64/lib_SoundAlive_play_plus_ver800.so"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/libaudiosaplus_sec_legacy.so" 0 0 644 "u:object_r:system_lib_file:s0"
ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/lib64/libsamsungSoundbooster_plus_legacy.so" 0 0 644 "u:object_r:system_lib_file:s0"
LOG_STEP_OUT

# Audio Eraser on playback (quick panel) is the VoiceBooster stage effect.
# The source stage_policy.conf only puts it on the deep buffer (media) output,
# which the SM8250 audio policy does not open: music plays on the primary
# output, so the effect was never created. Add it to the primary music
# sub-stages as well, the same way the media output declares it.
STAGE_POLICY="$WORK_DIR/system/system/etc/stage_policy.conf"
if [ -f "$STAGE_POLICY" ] && grep -q "STAGE_EFFECT_VOICE_BOOSTER" "$STAGE_POLICY"; then
    LOG_STEP_IN "- Adding VoiceBooster to the primary output stages"
    EVAL "awk '
        /^primary \\{/ { p = 1 }
        p && /^\\}/ { p = 0 }
        p && /^                    prefx STAGE_EFFECT_DOLBY\$/ { sub(/STAGE_EFFECT_DOLBY\$/, \"STAGE_EFFECT_VOICE_BOOSTER:lazy|STAGE_EFFECT_DOLBY\") }
        { print }
    ' \"$STAGE_POLICY\" > \"$STAGE_POLICY.tmp\" && mv -f \"$STAGE_POLICY.tmp\" \"$STAGE_POLICY\"" || return 1
    LOG_STEP_OUT
fi
unset STAGE_POLICY

# The source audio policy manager looks for playing tracks on the deep buffer
# output when "Separate app sound" is turned on, without checking that there is
# one. The SM8250 audio policy does not open it (music plays on the primary
# output), so audioserver crashed on a null pointer, and again after every
# restart since AudioService restores the setting. Use mPrimaryOutput instead
# of mDeepBufferOutput there. From GoRhanHee-World/UN1CA 56abd189f; the code is
# the same in the S23 donor (S911NKSS8GZL2).
AUDIO_POLICY="$WORK_DIR/vendor/etc/audio_policy_configuration_base.xml"
AUDIO_POLICY_LIB="$WORK_DIR/system/system/lib64/libaudiopolicymanagerdefault.so"
if [ -f "$AUDIO_POLICY" ] && [ -f "$AUDIO_POLICY_LIB" ] && ! grep -q "AUDIO_OUTPUT_FLAG_DEEP_BUFFER" "$AUDIO_POLICY"; then
    LOG_STEP_IN "- Fixing the separate app sound crash"
    # [ldr xN, [x20, #0x478]] -> [ldr xN, [x20, #0x68]]
    # The first three are in AudioPolicyManager::setMultiSoundEnabled(), the last one is in setLeakageProtectionEnabled()
    AUDIO_POLICY_PATCHES="
983e42f9e06d8fd2:983640f9e06d8fd2
953e42f9a0389cd2:953640f9a0389cd2
883e42f9004dbff2b70240f9:883640f9004dbff2b70240f9
883e42f9004dbff2750240f9:883640f9004dbff2750240f9
"
    # Other donors (tablets) may be built differently, so patch all of them or none
    AUDIO_POLICY_HEX="$(xxd -p -c 0 "$AUDIO_POLICY_LIB")"
    AUDIO_POLICY_FIT=true
    for p in $AUDIO_POLICY_PATCHES; do
        [ "$(grep -o "${p%%:*}" <<< "$AUDIO_POLICY_HEX" | wc -l)" = "1" ] || AUDIO_POLICY_FIT=false
    done
    if $AUDIO_POLICY_FIT; then
        for p in $AUDIO_POLICY_PATCHES; do
            HEX_PATCH "$AUDIO_POLICY_LIB" "${p%%:*}" "${p##*:}" || return 1
        done
    else
        LOGW "Unknown libaudiopolicymanagerdefault.so, separate app sound may crash audioserver"
    fi
    LOG_STEP_OUT
fi
unset AUDIO_POLICY AUDIO_POLICY_LIB AUDIO_POLICY_PATCHES AUDIO_POLICY_HEX AUDIO_POLICY_FIT p
