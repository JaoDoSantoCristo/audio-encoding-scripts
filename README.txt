This repository provides a few encoder scripts and a multithreaded wrapper.
See flac2m4a_threaded.sh for usage info.

Add the folder containing hires2standard.sh, flac2m4a_threaded.sh and 
mkdummies.sh to the PATH variable.

---- DEPENDENCIES ----

core:
- ffmpeg
- soxr
- gnu parallel
- flac
- imagemagick

enc_exhale.sh:
- exhale
- AtomicParsley

enc_fdk.sh:
- fdkaac
- AtomicParsley

enc_lame.sh:
- lame

enc_opus.sh:
- opus-tools

enc_vorbis.sh:
- vorbis
