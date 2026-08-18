shopt -s globstar
OUTPUT_DIR="_48000khz"

mkdir -p "$OUTPUT_DIR"

echo ""

for file in ./**/*.flac
do
	# sample_rate=$(ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate -of default=noprint_wrappers=1:nokey=1 "$file")
	# bit_depth=$(ffprobe -v error -select_streams a:0 -show_entries stream=bits_per_raw_sample -of default=noprint_wrappers=1:nokey=1 "$file")
	sample_rate=$(metaflac --show-sample-rate "$file")
	bit_depth=$(metaflac --show-bps "$file")
	og_sample_rate=$sample_rate

	filename=$(basename "$file")

	echo "$(tput bold)$filename:$(tput sgr0)"
	printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -

	if [[ "$sample_rate" -gt 48000 || "$bit_depth" -gt 16 ]]
	then
		echo "$(tput setaf 208)Converting (SR: "$sample_rate"Hz, BD: "$bit_depth"bits)$(tput sgr0)"

		if [[ "$sample_rate" -gt 48000 ]]
		then
			if [[ $(( $sample_rate % 48000 )) -eq 0 ]]
			then
				sample_rate=48000
			elif [[ $(( $sample_rate % 44100 )) -eq 0 ]]
			then
				sample_rate=44100
			else
				echo "$filename: $(tput setaf 196)Could not find appropriate sample rate, skipping. $(tput sgr0)"
				continue
			fi
		fi

		if [[ "$bit_depth" -gt 16 ]]
		then
			dither_scale=1
		else
			dither_scale=0
		fi

		if [[ "$sample_rate" -eq "$og_sample_rate" ]]
		then
			cutoff=1
			echo "Sample rate is the same, setting cutoff to 1."
		else
			cutoff=0.985
		fi

		echo "Sample rate set to "$sample_rate"Hz, 16bits."

		echo ""

		echo "Final command: ffmpeg -loglevel warning -i "$file" -c:v copy -c:a flac -compression_level 12 -af "aresample=$sample_rate:resampler=soxr:osf=s16:dither_method=low_shibata:dither_scale=$dither_scale:precision=33:cutoff=$cutoff" -y "$OUTPUT_DIR/$file""

		echo ""
	
		mkdir -p "$OUTPUT_DIR/${file%/*}"
		ffmpeg -loglevel warning -i "$file" -c:v copy -c:a flac -compression_level 8 -af "aresample=$sample_rate:resampler=soxr:osf=s16:dither_method=triangular_hp:dither_scale=$dither_scale:precision=28:cutoff=$cutoff" -y "$OUTPUT_DIR/$file"

		echo "$(tput setaf 46)Done!$(tput sgr0)"
	else
		echo "$(tput setaf 85)already <= 48000Hz, 16bit.$(tput sgr0)"
	fi
	printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -
	echo ' '
done
