set -e

# android will ignore AlbumArt.jpg and Folder.jpg images in the gallery
# these are standard WMP names
coverfilename="Folder"
coverformat="jpg"
coverfile="${coverfilename}.${coverformat}"

embed=1
extractcover=1

function check_exists {
	if [ -f "${FINAL_DIR}/${outfile}" ]
	then
		echo "There's an m4a here already!"
		exit 1
	fi
}

function xtract_cover {
	# windows workaround, neither metaflac nor imgmagick work properly on win

	metaflac "$file" --export-picture-to="$2"
	# extent can get pretty slow at times but it helps with cover quality
	# remove and lower the quality setting if need be
	mogrify -resize "1400x1400>" -quality 100 -define jpeg:extent="500kb" "$2"
	# mogrify -resize "1400x1400>" -quality 76 -strip "$2"
	mv -T "$2" "$1"
}

function get_encoder_target {
    echo "$OUTPUT_DIR"
}

export -f get_encoder_target
