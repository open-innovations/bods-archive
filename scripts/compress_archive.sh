#!/bin/bash
types=("gtfsrt" "sirivm")
# get yesterday's date
yesterday=$(date -v-1d +%F 2>/dev/null || date -d "yesterday" +%F)

for type in "${types[@]}"; do
    # compress today's binary files 
    # and remove the individual files
    archive="${BODSARCHIVE}/${type}/${type}-${yesterday}.tar.zst"
    tar --use-compress-program="zstd -9 --long=27" -cf "${archive}" "${BODSARCHIVE}/${type}/${yesterday}" && rm -rf "${BODSARCHIVE}/${type}/${yesterday}/"
    # set permissions
    chmod 755 $archive
done
