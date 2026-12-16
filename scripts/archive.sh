#!/bin/bash

set -euo pipefail
: "${BODSARCHIVE:?BODSARCHIVE must be set}"
BODSARCHIVE="${BODSARCHIVE%/}"
[[ -d "$BODSARCHIVE" ]] || { echo "Missing dir: $BODSARCHIVE" >&2; exit 1; }

v=0
types=("gtfsrt" "sirivm")
urls=("https://data.bus-data.dft.gov.uk/avl/download/gtfsrt" "https://data.bus-data.dft.gov.uk/avl/download/bulk_archive")
length=${#types[@]}
while [ $v -lt 2 ];
do
	# Get start time
	start=`date +%s`
	# Build the date part of the directory string
	dt="$(TZ=UTC date +"%Y%m%d")"
	# Loop over the types
	for (( j=0; j<${length}; j++ ));
	do
		type=${types[$j]}
		dir="${BODSARCHIVE}/${type}/$dt"
		timenow="$(TZ=UTC date +"%Y%m%dT%H%M%S")"
		zip_filename="$dir/${type}-${timenow}.zip"
		if [[ $type = "sirivm" ]]
		then
			ext="xml"
		else
			ext="bin"
		fi

		extracted_filename="$dir/${type}-${timenow}.${ext}"

		if [ ! -d "$dir" ]; then
			# Create directory and set permissions
			echo -e "Making \e[36m$dir\e[0m"
			mkdir -p "$dir"
			chmod 755 "$dir"
		fi
		# Download, extract directly to the target filename, and clean up the zip
		if curl "${urls[$j]}" -s --fail --max-time 25 --location --create-dirs -o "${zip_filename}" &&
			unzip -p "${zip_filename}" > "${extracted_filename}"; then
			chmod 644 "${extracted_filename}"
		else
			echo "Failed to fetch or extract ${type} at ${timenow}" >&2
			rm -f "${extracted_filename}"
		fi
		rm -f "${zip_filename}"
	done
	# Get end time
	end=`date +%s`
	# Calculate the time to sleep for (30s - time taken)
	wait=$((30-$((end-start))))
	if [ "$v" -eq 0 ] && [ "$wait" -gt 0 ]; then sleep "$wait"; fi
	v=$((v + 1))
done
