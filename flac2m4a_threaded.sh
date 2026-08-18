#!/bin/bash

TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd && echo -n x)"
export TOOL_DIR=$(printf "%s" "${TOOL_DIR%x}")

function clamp {
	local c_val="$1"
	local c_min="$2"
	local c_max="$3"
	
	if (( c_val < c_min ))
	then
		echo "$c_min"
	elif (( c_val > c_max ))
	then
		echo "$c_max"
	else
		echo "$c_val"
	fi
}

export -f clamp

function help {
	echo 
	echo "Multithreaded wrapper for batch encoding"
	echo "Syntax: flac2m4a_threaded <quality> <list of files> <jobs> <encoder script>"
	echo
}

if [[ ! -n "$1" || ! -n "$2" ]]
then
	help
	exit 1
fi

export TOTAL_CORES="$(nproc)"
export JOB_CORES="$(printf "%.0f" $((TOTAL_CORES / "$3")))"

CORE_OFFSET=0
if [[ "$3" -lt "$TOTAL_CORES" ]]
then
	CORE_OFFSET=1
fi
export CORE_OFFSET

mkdir -p "$TMPDIR/flac2m4atmp"

if [[ -f "_AAC-LC/processed.log" && "$2" == "." ]]
then
	find "$2" -type f -name "*.flac" | sort > "$TMPDIR/flac2m4atmp/files.tmp"
	comm -23 "$TMPDIR/flac2m4atmp/files.tmp" "$( sort _AAC-LC/processed.log )" > "$TMPDIR/flac2m4atmp/proclist.tmp"
	mapfile -t filelist < "$TMPDIR/flac2m4atmp/proclist.tmp"
else
	readarray -d '' filelist < <(find "$2" -type f -name "*.flac" -print0)
fi

function abort_jobs {
	echo "Aborting"
	cleanup
	exit 1
}

function cleanup {
	echo "Cleaning up."
	rm -rf "$TMPDIR/flac2m4atmp"
}

function get_cores {	
	local job_slot="$1"
	local start_core=$(( (job_slot - 1) * JOB_CORES ))
	local end_core=$(( start_core + JOB_CORES - 1 ))
	seq -s, "$start_core" "$end_core"
}

export -f get_cores


function cvert_job {
	local core_list=$(get_cores "$3")
	echo "Starting conversion on cores $core_list"
	taskset -c "$core_list" bash "${TOOL_DIR}/encoders/${4}" "$1" "$2"
	local OUTPUT_DIR="_AAC-LC"
	touch "${OUTPUT_DIR}/processed.log"
	echo "$2" >> "${OUTPUT_DIR}/processed.log"
}

export -f cvert_job

trap abort_jobs SIGINT 

#TARGET_DIR="$(bash -c \"source "${TOOL_DIR}/encoders/${4}" && get_encoder_target\")"
echo "Target directory is $TARGET_DIR"

parallel --bar -j "$3" "cvert_job $1 {} {%} \"$4\"" ::: "${filelist[@]}"
#rsgain easy -S -p mycustom-new -m MAX "${TARGET_DIR}"

cleanup

echo "Finished all operations."
exit 0
