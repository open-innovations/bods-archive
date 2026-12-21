#!/bin/bash
set -euo pipefail
: "${BODSARCHIVE:?BODSARCHIVE must be set}"
BODSARCHIVE="${BODSARCHIVE%/}"
[[ -d "$BODSARCHIVE" ]] || { echo "Missing dir: $BODSARCHIVE" >&2; exit 1; }

types=("gtfsrt" "sirivm")
# get yesterday's date in UTC
yesterday=$(TZ=UTC date -v-1d +%Y%m%d 2>/dev/null || TZ=UTC date -d "yesterday" +%Y%m%d)

[[ "$yesterday" =~ ^[0-9]{8}$ ]] || { echo "Invalid date: '$yesterday'" >&2; exit 1; }

for type in "${types[@]}"; do
    target_dir="${BODSARCHIVE}/${type}/${yesterday}"
    [[ -d "$target_dir" ]] || continue

    # compress yesterday's binary/xml files atomically and verify before deleting
    archive="${BODSARCHIVE}/${type}/${type}-${yesterday}.tar.zst"
    tmp_archive="${archive}.tmp"
    tar --use-compress-program="nice -n 19 zstd -12 -T12 --long=27" -C "${BODSARCHIVE}/${type}" -cf "${tmp_archive}" "${yesterday}"
    zstd -t "${tmp_archive}" >/dev/null
    mv "${tmp_archive}" "${archive}"
    chmod 644 "${archive}"

    # remove the individual binary or xml files
    find "$target_dir" -maxdepth 1 -type f \( -name '*.bin' -o -name '*.xml' \) -delete
    # remove the target_dir (only works if empty)
    rmdir "$target_dir"
done
