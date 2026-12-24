#!/usr/bin/env bash
# make.sh <id>: one film of sources.json, as out/<id>-4k.mp4 (HEVC; none where its source is no 4K), out/<id>-1k.mp4 (H.264,
# for every browser), out/<id>.webp, out/<id>.txt. At most 40 seconds: a site of GitHub Pages holds 1 GB.
# One whole picture alone, the first: each further one is seen as a small jerk. Repeated pictures go out first; one that is slowed gets pictures in between, 60 a second, four parts of it side by side.
set -euo pipefail
id=$1; mkdir -p out part
get() { jq -r --arg id "$id" ".films[] | select(.id == \$id) | $1" sources.json; }
src=$(get .source) at=$(get .at) take=$(get .take) slow=$(get '.slow // 1') crop=$(get '.crop // "iw:ih"') tone=$(get '.tone // "null"')
big=4k to=3840:2160; [ "$(get '.hd // false')" = true ] && big=hd to=1920:1080
size="crop=$crop,scale=$to:force_original_aspect_ratio=increase:flags=lanczos,crop=$to"
most=$(jq -n "40 * 30 / $slow | floor")
once="mpdecimate=hi=256:lo=128:frac=0.1"; [ "$(get '.repeats // false')" = true ] || once=null
plain=(-c:v libx264 -preset ultrafast -crf 6 -pix_fmt yuv420p)
# Its own pictures, each once, counted 30 to a second.
for try in 1 2 3 4 5; do
  ffmpeg -v error -y -reconnect 1 -reconnect_streamed 1 -reconnect_on_network_error 1 -ss "$at" -t "$take" -i "$src" -an \
    -vf "$size,$once,setpts=N/30/TB" -r 30 -frames:v "$most" "${plain[@]}" own.mkv && break
  [ "$try" = 5 ] && exit 1; sleep $((try * 20))
done
if [ "$slow" = 1 ]; then
  rate=30; mv own.mkv master.mkv
else
  rate=60; n=$(ffprobe -v error -count_packets -show_entries stream=nb_read_packets -of csv=p=0 own.mkv | tr -dc 0-9)
  # A part is asked for with six pictures more on each side, which it needs to see how things move, and gives its own time alone.
  for k in 0 1 2 3; do
    a=$((n * k / 4)) b=$((n * (k + 1) / 4)); from=$((a > 6 ? a - 6 : 0))
    [ $k = 3 ] && b=$((n - 6))
    start=$(jq -n "($a - $from) / 30 * $slow") end=$(jq -n "($b - $from) / 30 * $slow")
    ffmpeg -v error -y -i own.mkv -vf "select='between(n,$from,$((b + 6)))',setpts=N/30*$slow/TB,minterpolate=fps=60:mi_mode=mci:mc_mode=aobmc:vsbmc=1:me=epzs,trim=start=$start:end=$end,setpts=PTS-STARTPTS" \
      -r 60 "${plain[@]}" "part/$k.mkv" &
  done
  wait
  printf "file '%s'\n" "$PWD"/part/{0,1,2,3}.mkv > part/list
  ffmpeg -v error -y -f concat -safe 0 -i part/list -c copy master.mkv
fi
if [ $big = 4k ]; then
  ffmpeg -v error -y -i master.mkv -vf "$tone,format=yuv420p" -r $rate -c:v libx265 -preset fast -crf 22 -tag:v hvc1 \
    -x265-params "log-level=error:keyint=-1:scenecut=0:vbv-maxrate=9000:vbv-bufsize=18000" -movflags +faststart "out/$id-$big.mp4"
fi
look=20 rate_most=7M; [ $big = 4k ] && look=26 rate_most=3500k
ffmpeg -v error -y -i master.mkv -vf "$tone,scale=1920:1080:flags=lanczos,format=yuv420p" -r $rate -c:v libx264 -preset slow -crf $look \
  -g 99999 -sc_threshold 0 -maxrate $rate_most -bufsize 14M -movflags +faststart "out/$id-1k.mp4"
ffmpeg -v error -y -i "out/$id-1k.mp4" -frames:v 1 -vf "scale=1280:-1" -c:v libwebp -quality 72 "out/$id.webp"
long=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "out/$id-1k.mp4")
ffmpeg -v error -y -i "out/$id-1k.mp4" -vf "fps=8/$long,scale=400:-1,tile=8x1" -frames:v 1 "out/$id-strip.jpg"
# How much each picture differs from the one before: a repeated one shows as the least, a cut as the most.
move=$(ffmpeg -v error -i "out/$id-1k.mp4" -vf "scale=640:-1,tblend=all_mode=difference,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -f null - |
  grep YAVG | cut -d= -f2 | sort -n | awk '{a[NR]=$1} END{printf "least %s, tenth %s, middle %s, most %s", a[1], a[int(NR/10)+1], a[int(NR/2)], a[NR]}')
echo "$id: $long s, $rate a second, 4k $(($(stat -c %s "out/$id-4k.mp4" 2> /dev/null || echo 0) / 1000000)) MB, 1k $(($(stat -c %s "out/$id-1k.mp4") / 1000000)) MB, movement $move" | tee "out/$id.txt"
