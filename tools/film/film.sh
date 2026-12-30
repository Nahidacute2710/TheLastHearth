#!/bin/bash
# D6: records seconds of a bot's game as pictures, and the game's sound without the music.
# usage: tools/film/film.sh TAKE SCRIPT SIZE FROM-TO[,FROM-TO..] EVERY [bot arguments...]
#   SCRIPT: staged_film (FROM-TO is the word cue; shot=<name>, see tests/bot/film_director.gd)
#           | boss_bot | bot_runner | menu_film (in tests/bot/)   SOUND=1 records the sound too (slow)
#   GODOT=<godot binary>  FILM=<folder for takes, default /tmp/film>
# Runs are not repeatable frame by frame: scout wide and small first, then record a wide range at
# 1920x1080 and choose the seconds from what was recorded (contact.py).
set -e
take=$1; script=$2; size=$3; range=$4; every=$5; shift 5
film=${FILM:-/tmp/film}; mkdir -p "$film"
cd "$(dirname "$0")/../../the-last-hearth"
movie=(); [ -n "$SOUND" ] && movie=(--write-movie "$film/$take.avi")
XDG_DATA_HOME="$film/home_$take" xvfb-run -a -s "-screen 0 1920x1080x24" "${GODOT:?set GODOT}" --path . --fixed-fps 60 "${movie[@]}" \
	-s "res://tests/bot/$script.gd" -- size="$size" lang="${LANG_CODE:-en}" shoot="$range" every="$every" nomusic=1 frames="$film/$take" "$@" > "$film/$take.log" 2>&1
# A staged take (range "cue") counts its pictures from the moment the director says so; so does its sound.
rolled=$(grep -a "^ROLL " "$film/$take.log" | cut -d' ' -f2)
[ -n "$SOUND" ] && ffmpeg -v error -y -ss "$(python3 -c "print(${rolled:-0} / 60)")" -i "$film/$take.avi" -vn "$film/$take.wav" && rm "$film/$take.avi"
