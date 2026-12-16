#!/bin/bash

set -euo pipefail
: "${BODSARCHIVE:?BODSARCHIVE must be set}"
BODSARCHIVE="${BODSARCHIVE%/}"
[[ -d "$BODSARCHIVE" ]] || { echo "Missing dir: $BODSARCHIVE" >&2; exit 1; }

regions=("yorkshire" "west_midlands" "wales" "south_west" "south_east" "scotland" "north_east" "north_west" "london" "east_midlands" "east_anglia")

# save all files to the same directory so we can zip them together at the end
timetable_dir="${BODSARCHIVE}/timetables"
dt="$(TZ=UTC date +"%Y%m%d")"
[[ "$dt" =~ ^[0-9]{8}$ ]] || { echo "Invalid date: '$dt'" >&2; exit 1; }

dir="${timetable_dir}/${dt}"
zip_path="${timetable_dir}/timetables-${dt}.zip"
for i in "${regions[@]}"; do

  url="https://data.bus-data.dft.gov.uk/timetable/download/gtfs-file/$i/"

  # Let's explicitly create the directory if it doesn't exist
  if [ ! -d "$dir" ]; then
    # Create directory and set permissions
    echo -e "Making \e[36m$dir\e[0m"
    mkdir -p "$dir"
    chmod 755 "$dir"
  fi

  file="${dir}/itm_${i}_gtfs_${dt}.zip"

  # Now save the file if we don't already have it
  if [[ -e "$file" ]]; then
    echo -e "File \e[36m$file\e[0m exists"
  else
    if curl "$url" -s --fail --location --create-dirs -o "$file"; then
      chmod 644 "$file"
    else
      echo "Failed to download timetable for ${i}" >&2
      rm -f "$file"
    fi
  fi

done

# Move the files into a single zip in store mode and remove the empty directory
if [ -d "$dir" ]; then
  zip -j -m -r -0 "${zip_path}" "${dir}" && rmdir "${dir}"
  chmod 644 "${zip_path}"
fi

