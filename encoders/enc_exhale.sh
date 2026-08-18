export OUTPUT_DIR="_xHE-AAC"
TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd && echo -n x)"
TOOL_DIR=$(printf "%s" "${TOOL_DIR%x}")
source "${TOOL_DIR}/globals.sh"

function help {
	echo
	echo "Wrapper for exhale"
	echo "usage: flac2m4a_threaded <quality> <file>"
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

flac -d -c "$file" | exhale $1 "$tmpfile"

mkdir -p "$FINAL_DIR"

echo -n "Ripping cover... "

if [[ "$extractcover" -eq 1 && ! -e "${FINAL_DIR}/${coverfile}" ]]
then
	xtract_cover "${FINAL_DIR}/${coverfile}"
	echo "Done."
else
	echo "Cover already exists."
fi

echo -n "Embedding metadata... "
ffmpeg -v 16 -n -i "$tmpfile" -i "$file" -map 0 -map_metadata 1 -c copy -c:v copy "${FINAL_DIR}/${outfile}"
AtomicParsley "${FINAL_DIR}/${outfile}" \
  --encodedBy "exhale" \
  --overWrite
rm "$tmpfile"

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
