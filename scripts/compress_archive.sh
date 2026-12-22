#!/bin/bash
set -euo pipefail
: "${BODSARCHIVE:?BODSARCHIVE must be set}"
BODSARCHIVE="${BODSARCHIVE%/}"
[[ -d "$BODSARCHIVE" ]] || { echo "Missing dir: $BODSARCHIVE" >&2; exit 1; }

types=("gtfsrt" "sirivm")
zstd_bin="$(command -v zstd)" || { echo "zstd not found in PATH" >&2; exit 1; }

if [[ $# -gt 1 ]]; then
    echo "Usage: $0 [YYYYMMDD]" >&2
    exit 1
fi

if [[ $# -eq 1 ]]; then
    target_date="$1"
else
    # get yesterday's date in UTC
    target_date=$(TZ=UTC date -v-1d +%Y%m%d 2>/dev/null || TZ=UTC date -d "yesterday" +%Y%m%d)
fi

[[ "$target_date" =~ ^[0-9]{8}$ ]] || { echo "Invalid date: '$target_date'" >&2; exit 1; }

for type in "${types[@]}"; do
    target_dir="${BODSARCHIVE}/${type}/${target_date}"
    [[ -d "$target_dir" ]] || continue

    # compress the day's binary/xml files atomically and verify before deleting
    archive="${BODSARCHIVE}/${type}/${type}-${target_date}.tar.zst"
    tmp_archive="${archive}.tmp"
    tar --use-compress-program="nice -n 19 ${zstd_bin} -12 -T12 --long=27" -C "${BODSARCHIVE}/${type}" -cf "${tmp_archive}" "${target_date}"
    "$zstd_bin" -t "${tmp_archive}" >/dev/null
    mv "${tmp_archive}" "${archive}"
    chmod 644 "${archive}"

    # remove the individual binary or xml files
    find "$target_dir" -maxdepth 1 -type f \( -name '*.bin' -o -name '*.xml' \) -delete
    # remove the target_dir (only works if empty)
    rmdir "$target_dir"
done
