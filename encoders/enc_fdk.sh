export OUTPUT_DIR="_AAC-LC"
TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd && echo -n x)"
TOOL_DIR=$(printf "%s" "${TOOL_DIR%x}")
source "${TOOL_DIR}/globals.sh"

function help {
	echo
	echo "Wrapper for fdkaac"
	echo "usage: enc_fdk <quality> <file>"
	echo " add c to beginning of quality string for cbr"
	echo " accepts 1-5 for vbr"
	echo
}

if [[ ! -n "$1" || ! -n "$2" ]]
then
	help
	exit 0
fi

mkdir -p "$OUTPUT_DIR"

echo ' '

file="$2"

if [ ! -f "$file" ]
then
	echo "$file doesn't exist, Bitch!"
	exit 1
fi

sample_rate=$(metaflac --show-sample-rate "$file")

mkdir -p "${TMPDIR}/flac2m4atmp"

filename=$(basename "$file")
filenoext="${filename%.flac}"
outfile="${filenoext}.m4a"
trackid="$(cksum "$file" | awk '{print $1}') $filenoext"
tmpfile="${TMPDIR}/flac2m4atmp/${trackid}.tmp.m4a"
FINAL_DIR="$OUTPUT_DIR/${file%"${filename}"}"

check_exists

mkdir -p "$FINAL_DIR"
printf "$trackid" > "${FINAL_DIR}/.coverlock"

echo "$(tput bold)$filename:$(tput sgr0)"
printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -

if [[ "$sample_rate" -gt 48000 ]]
then
	echo "$(tput setaf 208)Sample rate too high, downsample to 48000.$(tput sgr0)"
	exit 1
fi

qparm=""
if [[ "${1:0:1}" == "c" ]] # cbr mode
then
	qparm="-b $(( ${1:1} * 1000 ))"
else # vbr mode
	if [ "$1" -eq "$1" ]
	then
		qparm="-m ${1:0:1}"
	else
		echo "Cannot parse quality string"
		exit 1
	fi
fi

# flac -d -c "$file" | fdkaac -w "$(( sample_rate / 2 ))" -m $1 - -o "$tmpfile"
flac -d -c "$file" | fdkaac $qparm - -o "$tmpfile"
# ffmpeg -v 16 -n -i "$file" -map 0:a -c:a aac -b:a 128k "${FINAL_DIR}/${outfile}"

echo -n "Embedding metadata... "
ffmpeg -v 16 -n -i "$tmpfile" -i "$file" -map 0 -map_metadata 1 -c copy -c:v copy "${FINAL_DIR}/${outfile}"

# i fucking hate this standard
AtomicParsley "${FINAL_DIR}/${outfile}" \
  --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_TRACK_GAIN "$file" | cut -d'=' -f2-)" name=replaygain_track_gain domain=com.apple.iTunes \
  --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_TRACK_PEAK "$file" | cut -d'=' -f2-)" name=replaygain_track_peak domain=com.apple.iTunes \
  --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_ALBUM_GAIN "$file" | cut -d'=' -f2-)" name=replaygain_album_gain domain=com.apple.iTunes \
  --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_ALBUM_PEAK "$file" | cut -d'=' -f2-)" name=replaygain_album_peak domain=com.apple.iTunes \
  --encodedBy "fdkaac" \
  --overWrite
rm "$tmpfile"

echo -n "Ripping cover... "

if [[ "$extractcover" -eq 1 && ( ! -e "${FINAL_DIR}/${coverfile}" && "$(cat "${FINAL_DIR}/.coverlock")" == "$trackid" ) ]]
then
	# metaflac "$file" --export-picture-to - | magick - -resize "1000x1000>" -quality 75 "${FINAL_DIR}/${coverfile}"
	xtract_cover "${FINAL_DIR}/${coverfile}" "${tmpfile}.${coverformat}"
	rm "${FINAL_DIR}/.coverlock)"
	echo "Done."
else
	echo "Cover already exists."
fi

if [ "$embed" -eq 1 ]
then
	metaflac "$file" --export-picture-to - | magick - -resize "700x700>" "${tmpfile}.jpg"
	AtomicParsley "${FINAL_DIR}/${outfile}" --artwork "${tmpfile}.jpg" --overWrite
	rm "${tmpfile}.jpg"
fi

echo "Done."
# rmdir --ignore-fail-on-non-empty ".tmp"

echo "$(tput setaf 46)Done!$(tput sgr0)"

printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -
echo ' '
exit 0
