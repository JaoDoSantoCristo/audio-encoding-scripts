export OUTPUT_DIR="_AAC-LC"
TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd && echo -n x)"
TOOL_DIR=$(printf "%s" "${TOOL_DIR%x}")
source "${TOOL_DIR}/globals.sh"

function help {
	echo
	echo "Wrapper for qaac"
	echo "usage: enc_qaac <quality> <file>"
	echo " quality arg without -"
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

echo "$(tput bold)$filename:$(tput sgr0)"
printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -

if [[ "$sample_rate" -gt 48000 ]]
then
	echo "$(tput setaf 208)Sample rate too high, downsample to 48000.$(tput sgr0)"
	exit 1
fi

qparm="-${1}"

mkdir -p "$FINAL_DIR"

"${TOOL_DIR}/QAAC/qaac64.exe" --threading -q2 "$qparm" "$file" -o "${FINAL_DIR}/${outfile}"

echo -n "Ripping cover... "

if [[ "$extractcover" -eq 1 && ! -e "${FINAL_DIR}/${coverfile}" ]]
then
	xtract_cover "${FINAL_DIR}/${coverfile}"
	echo "Done."
else
	echo "Cover already exists."
fi

# i fucking hate this standard
#AtomicParsley "${FINAL_DIR}/${outfile}" \
# --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_TRACK_GAIN "$file" | cut -d'=' -f2-)" name=replaygain_track_gain domain=com.apple.iTunes \
# --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_TRACK_PEAK "$file" | cut -d'=' -f2-)" name=replaygain_track_peak domain=com.apple.iTunes \
# --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_ALBUM_GAIN "$file" | cut -d'=' -f2-)" name=replaygain_album_gain domain=com.apple.iTunes \
# --rDNSatom "$(metaflac --show-tag=REPLAYGAIN_ALBUM_PEAK "$file" | cut -d'=' -f2-)" name=replaygain_album_peak domain=com.apple.iTunes \
# --overWrite

if [ "$embed" -eq 1 ]
then
	metaflac "$file" --export-picture-to - | magick - -resize "700x700>" "${tmpfile}.jpg"
	AtomicParsley "${FINAL_DIR}/${outfile}" --artwork "${tmpfile}.jpg" --overWrite
	rm "${tmpfile}.jpg"
fi

add_dummy

echo "Done."
# rmdir --ignore-fail-on-non-empty ".tmp"

echo "$(tput setaf 46)Done!$(tput sgr0)"

printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -
echo ' '
exit 0
