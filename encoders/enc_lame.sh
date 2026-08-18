export OUTPUT_DIR="_MP3"
TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd && echo -n x)"
TOOL_DIR=$(printf "%s" "${TOOL_DIR%x}")
source "${TOOL_DIR}/globals.sh"

function help {
	echo
	echo "Wrapper for fdkaac"
	echo "usage: enc_lame <quality> <file>"
	echo " add c to beginning of quality string for cbr"
	echo " accepts 0-9 for vbr"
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
outfile="${filenoext}.mp3"
trackid="$(cksum "$file" | awk '{print $1}') $filenoext"
tmpfile="${TMPDIR}/flac2m4atmp/${trackid}.tmp.mp3"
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
	qparm=("-b:a" "$(( ${1:1} ))")
else # vbr mode
	if [ "$1" -eq "$1" ]
	then
		qparm=("-q:a" "${1:0:1}")
	else
		echo "Cannot parse quality string"
		exit 1
	fi
fi

if [ "$embed" -ne 1 ]
then
	coverart_parms=("-vn")
else
  coverart_parms=("-vf" "scale=w='min(700,iw)':h='min(700,ih)':force_original_aspect_ratio=decrease:flags=lanczos" "-huffman" "optimal" "-q:v" "5" "-c:v" "mjpeg")
fi


# flac -d -c "$file" | fdkaac -w "$(( sample_rate / 2 ))" -m $1 - -o "$tmpfile"
ffmpeg -y -i "$file" "${coverart_parms[@]}" -c:a libmp3lame "${qparm[@]}" -id3v2_version 4 -compression_level 0 "${FINAL_DIR}/${outfile}"
# ffmpeg -v 16 -n -i "$file" -map 0:a -c:a aac -b:a 128k "${FINAL_DIR}/${outfile}"

echo -n "Ripping cover... "

if [[ "$extractcover" -eq 1 && ( ! -e "${FINAL_DIR}/${coverfile}" && "$(cat "${FINAL_DIR}/.coverlock")" == "$trackid" ) ]]
then
	# metaflac "$file" --export-picture-to - | magick - -resize "1000x1000>" -quality 75 "${FINAL_DIR}/${coverfile}"
	xtract_cover "${FINAL_DIR}/${coverfile}" "${tmpfile}.${coverformat}"
	rm "${FINAL_DIR}/.coverlock"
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
