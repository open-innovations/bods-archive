#!/bin/bash
v=0
types=("gtfsrt" "sirivm")
urls=("https://data.bus-data.dft.gov.uk/avl/download/gtfsrt" "https://data.bus-data.dft.gov.uk/avl/download/bulk_archive")
length=${#types[@]}
while [ $v -lt 2 ];
do
	# Get start time
	start=`date +%s`
	# Build the date part of the directory string
	dtdir="$(TZ=UTC date +"%Y%m%d")"
	# Loop over the types
	for (( j=0; j<${length}; j++ ));
	do
		type=${types[$j]}
		dir="${BODSARCHIVE}/${type}/$dtdir"
		timenow="$(TZ=UTC date +"%Y%m%dT%H%M%S")"
		zip_filename="$dir/${type}-${timenow}.zip"
		unzip_dir="${BODSARCHIVE}/${type}/20261216"
		if [[ $type = "sirivm" ]]
		then 
			unzipped_file="${unzip_dir}/siri.xml"
			ext="xml"
		else
			unzipped_file="${unzip_dir}/gtfsrt.bin"
			ext="bin"
		fi
		
		extracted_filename="$dir/${type}-${timenow}.${ext}"

		if [ ! -d "$dir" ]; then
			# Create directory and set permissions
			echo -e "Making \e[36m$dir\e[0m"
			mkdir -p $dir
			chmod 755 $dir
		fi
		# Download file
		curl "${urls[$j]}" -s --location --create-dirs -o "${zip_filename}" && chmod 0755 "${_}";
		# Unzip the file
		unzip "${zip_filename}" -d "${unzip_dir}" &&
		# Rename it
		mv "${unzipped_file}" "${extracted_filename}" &&
		# Remove the zip file
		rm "${zip_filename}"
	done
	# Get end time
	end=`date +%s`
	# Calculate the time to sleep for (30s - time taken)
	wait=$((30-$((end-start))))
	if [ $v -eq 0 ]; then
		sleep $wait
	fi
	((v++))
done
