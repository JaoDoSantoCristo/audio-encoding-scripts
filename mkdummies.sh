function help {
	echo 
	echo "Dummy file generator"
	echo "Syntax: mkdummies <folder> <list of files>"
	echo
}

if [[ ! -n "$1" || ! -n "$2" ]]
then
	help
	exit 1
fi
mkdir -p "$1"

find "$2" -type f -name "*.flac" | sort > "$1/processed.log"

echo "Finished all operations."
exit 0
