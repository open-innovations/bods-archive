#!/bin/bash
set -euo pipefail

: "${BODSARCHIVE:?BODSARCHIVE must be set}"
: "${BODSBACKUP:?BODSBACKUP must be set}"
BODSARCHIVE="${BODSARCHIVE%/}"
BODSBACKUP="${BODSBACKUP%/}"

[[ -d "$BODSARCHIVE" ]] || { echo "Missing dir: $BODSARCHIVE" >&2; exit 1; }
[[ -d "$BODSBACKUP" ]] || { echo "Missing dir: $BODSBACKUP" >&2; exit 1; }

if [[ $# -ne 0 && $# -ne 2 ]]; then
    echo "Usage: $0 [START_YYYYMMDD END_YYYYMMDD]" >&2
    exit 1
fi

start_date="${1:-20261105}"
end_date="${2:-20261215}"

[[ "$start_date" =~ ^[0-9]{8}$ ]] || { echo "Invalid start date: '$start_date'" >&2; exit 1; }
[[ "$end_date" =~ ^[0-9]{8}$ ]] || { echo "Invalid end date: '$end_date'" >&2; exit 1; }
[[ "$start_date" -le "$end_date" ]] || { echo "Start date must be <= end date" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

next_day() {
    local d="$1"
    TZ=UTC date -j -v+1d -f "%Y%m%d" "$d" +%Y%m%d 2>/dev/null || \
        TZ=UTC date -d "${d:0:4}-${d:4:2}-${d:6:2} +1 day" +%Y%m%d
}

day="$start_date"
while [[ "$day" -le "$end_date" ]]; do
    mm="${day:4:2}"
    dd="${day:6:2}"
    archive="${BODSARCHIVE}/gtfsrt/gtfsrt-${day}.tar.zst"

    if [[ -f "$archive" ]]; then
        echo "Skipping ${day}: archive already exists (${archive})"
        day="$(next_day "$day")"
        continue
    fi

    src_dir="${BODSBACKUP}/gtfsrt/${mm}/${dd}"
    if [[ ! -d "$src_dir" ]]; then
        echo "Skipping ${day}: backup dir not found (${src_dir})"
        day="$(next_day "$day")"
        continue
    fi

    shopt -s nullglob
    zips=("$src_dir"/gtfsrt-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]T[0-9][0-9][0-9][0-9][0-9][0-9].zip)
    shopt -u nullglob

    if [[ ${#zips[@]} -eq 0 ]]; then
        echo "Skipping ${day}: no timestamped gtfsrt .zip files in ${src_dir}"
        day="$(next_day "$day")"
        continue
    fi

    dest_dir="${BODSARCHIVE}/gtfsrt/${day}"
    mkdir -p "$dest_dir"
    chmod 755 "$dest_dir"

    echo "Processing ${day}: extracting ${#zips[@]} files from ${src_dir}..."
    extracted=0
    failed=0
    for zip_file in "${zips[@]}"; do
        base="$(basename "$zip_file" .zip)"
        out_file="${dest_dir}/${base}.bin"
        if unzip -p "$zip_file" > "$out_file"; then
            chmod 644 "$out_file"
            extracted=$((extracted + 1))
        else
            echo "Warning: failed to extract ${zip_file}" >&2
            rm -f "$out_file"
            failed=$((failed + 1))
        fi
    done

    if [[ "$extracted" -eq 0 ]]; then
        echo "Skipping ${day}: all extractions failed (${failed} failed)" >&2
        rmdir "$dest_dir" 2>/dev/null || true
        day="$(next_day "$day")"
        continue
    fi

    echo "Compressing ${day} (${extracted} extracted, ${failed} failed)..."
    "${SCRIPT_DIR}/compress_archive.sh" "$day"

    day="$(next_day "$day")"
done
