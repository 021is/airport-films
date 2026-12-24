#!/usr/bin/env bash
# make.sh <id>: one film of sources.json, as out/<id>-4k.mp4 (HEVC), out/<id>-2k.mp4 (H.264), out/<id>.webp, out/<id>.txt.
# Repeated pictures go out first; one that is slowed gets true pictures in between, 60 a second.
set -euo pipefail
id=$1; mkdir -p out
get() { jq -r --arg id "$id" ".films[] | select(.id == \$id) | $1" sources.json; }
src=$(get .source) at=$(get .at) take=$(get .take) slow=$(get '.slow // 1') crop=$(get '.crop // "iw:ih"') tone=$(get '.tone // "null"')
f="crop=$crop,scale=3840:2160:force_original_aspect_ratio=increase:flags=lanczos,crop=3840:2160"
rate=30
[ "$(get '.repeats // false')" = true ] && f="$f,mpdecimate=hi=256:lo=128:frac=0.1,setpts=N/30/TB"
[ "$slow" != 1 ] && rate=60 && f="$f,setpts=$slow*PTS,minterpolate=fps=60:mi_mode=mci:mc_mode=aobmc:vsbmc=1:me=epzs"
ffmpeg -v error -y -ss "$at" -t "$take" -i "$src" -an -vf "$f,$tone,format=yuv420p" -r "$rate" -c:v libx264 -preset ultrafast -crf 8 master.mkv
ffmpeg -v error -y -i master.mkv -c:v libx265 -preset medium -crf 20 -tag:v hvc1 \
  -x265-params "log-level=error:keyint=$((rate * 10)):vbv-maxrate=16000:vbv-bufsize=32000" -movflags +faststart "out/$id-4k.mp4"
ffmpeg -v error -y -i master.mkv -vf "scale=2560:1440:flags=lanczos" -c:v libx264 -preset slow -crf 19 -maxrate 14M -bufsize 28M \
  -movflags +faststart "out/$id-2k.mp4"
ffmpeg -v error -y -i master.mkv -frames:v 1 -vf "scale=1280:-1" -c:v libwebp -quality 72 "out/$id.webp"
long=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "out/$id-2k.mp4")
ffmpeg -v error -y -i master.mkv -vf "fps=8/$long,scale=400:-1,tile=8x1" -frames:v 1 "out/$id-strip.jpg"
# How much each picture differs from the one before: a repeated one shows as the least, a cut as the most.
move=$(ffmpeg -v error -i "out/$id-2k.mp4" -vf "scale=640:-1,tblend=all_mode=difference,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -f null - |
  grep YAVG | cut -d= -f2 | sort -n | awk '{a[NR]=$1} END{printf "least %s, tenth %s, middle %s, most %s", a[1], a[int(NR/10)+1], a[int(NR/2)], a[NR]}')
echo "$id: $long s, $rate a second, 4k $(($(stat -c %s "out/$id-4k.mp4") / 1000000)) MB, 2k $(($(stat -c %s "out/$id-2k.mp4") / 1000000)) MB, movement $move" | tee "out/$id.txt"
