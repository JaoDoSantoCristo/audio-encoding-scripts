export OUTPUT_DIR="_OPUS"
TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd && echo -n x)"
TOOL_DIR=$(printf "%s" "${TOOL_DIR%x}")
source "${TOOL_DIR}/globals.sh"

function help {
	echo
	echo "Wrapper for opusenc"
	echo "usage: enc_opus <bitrate> <file>"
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
outfile="${filenoext}.opus"
trackid="$(cksum "$file" | awk '{print $1}') $filenoext"
tmpfile="${TMPDIR}/flac2m4atmp/${trackid}.tmp.opus"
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

qparm="$1"

skip_cover=""
if [ "$embed" -neq 1 ]
then
 skip_cover="--discard-pictures"
else
	metaflac "$file" --export-picture-to - | magick - -resize "700x700>" -quality 75 "${tmpfile}.jpg"
	skip_cover="--picture "${tmpfile}.jpg""
fi


# flac -d -c "$file" | fdkaac -w "$(( sample_rate / 2 ))" -m $1 - -o "$tmpfile"
opusenc "$skip_cover" --music --bitrate "$qparm" "$file" "${FINAL_DIR}/${outfile}"
# ffmpeg -v 16 -n -i "$file" -map 0:a -c:a aac -b:a 128k "${FINAL_DIR}/${outfile}"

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

echo "Done."
# rmdir --ignore-fail-on-non-empty ".tmp"

echo "$(tput setaf 46)Done!$(tput sgr0)"

printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' -
echo ' '
exit 0
