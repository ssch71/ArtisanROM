#!/usr/bin/env bash
# The dual-SIM models use the RIL libraries UN1CA ships on every sm8250 phone. Check that libsec-ril.so has two slots
# and that libSemTelephonyProps.so has every symbol both need: a missing one only shows up as rild failing to start.
set -euo pipefail

[ "$#" = 1 ] || { echo "Usage: $0 <vendor lib64 folder>" >&2; exit 1; }

size=$(readelf -Ws --wide "$1/libsec-ril.so" | awk '$8 == "_ZN6Region9mInstanceE" { print $3 }' | sort -un | head -n 1)
[ "${size:-0}" -ge 16 ] || { echo "libsec-ril.so has Region::mInstance size '$size', two slots need 16" >&2; exit 1; }

missing=$(LC_ALL=C comm -13 \
    <(readelf -Ws --wide "$1/libSemTelephonyProps.so" | awk '$7 != "UND" { sub(/@.*/, "", $8); print $8 }' | LC_ALL=C sort -u) \
    <(readelf -Ws --wide "$1/libsec-ril.so" "$1/libril_sem.so" \
        | awk '$7 == "UND" && $8 ~ /SemTelephonyProps/ { sub(/@.*/, "", $8); print $8 }' | LC_ALL=C sort -u))
[ ! "$missing" ] || { printf 'libSemTelephonyProps.so lacks:\n%s\n' "$missing" >&2; exit 1; }
