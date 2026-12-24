#!/usr/bin/env bash
# list.sh: the site: every film that was made, and films.json, which names them for the Airport. File names are bare:
# the Airport puts this site's address before them itself. Each carries a piece of its checksum, so a new cut is a new name.
set -euo pipefail
mkdir -p site && cp README.md site/
# The best first (first), then the others, as long as they fit: GitHub Pages serves 1 GB a site at the most.
# A heavy film is cut to a shorter loop, its pictures as they are: both files together at most each bytes, but never under least seconds.
most=960000000 used=0 each=17000000 least=16
shorten() { # shorten <id>: the loop as long as it may be, in the place of the whole one
  local long bytes f; long=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "made/$1-1k.mp4"); bytes=$(cat "made/$1"-?k.mp4 | wc -c)
  long=$(jq -n "[$long, ([$least, $long * $each / $bytes] | max)] | if .[1] < .[0] - 1 then .[1] else 0 end"); [ "$long" != 0 ] || return 0
  for f in "made/$1"-?k.mp4; do
    ffmpeg -v error -y -i "$f" -t "$long" -c copy -movflags +faststart cut.mp4 < /dev/null && mv cut.mp4 "$f"
  done
}
jq -c '.first as $f | [$f[] as $i | .films[] | select(.id == $i)] + [.films[] | select(.id as $i | $f | index($i) | not)] | .[]' sources.json > order.txt
while read -r film; do
  id=$(jq -r .id <<<"$film")
  [ -f "made/$id-1k.mp4" ] || continue
  # A film that stutters is not shown: more than one whole picture is a jerk, one picture in ten that stands still a frozen film.
  whole=$(ffprobe -v error -select_streams v -show_entries packet=flags -of csv=p=0 "made/$id-1k.mp4" | grep -c K)
  still=$(sed -E 's/.*tenth ([0-9.]+), middle ([0-9.]+).*/\1 \2/' "made/$id.txt" | awk '{print ($1 < $2 / 10) ? "yes" : "no"}')
  if [ "$whole" != 1 ] || [ "$still" = yes ]; then echo "::error::$id stutters: $whole whole pictures, frozen: $still" >&2; continue; fi
  shorten "$id"; size=$(cat "made/$id"-?k.mp4 "made/$id.webp" | wc -c)
  if [ $((used + size)) -gt $most ]; then echo "::notice::$id has no room: $((size / 1000000)) MB" >&2; continue; fi
  used=$((used + size)) files='[]'
  still="$id-$(sha256sum "made/$id.webp" | cut -c1-8).webp"; cp "made/$id.webp" "site/$still"
  add() { local name; name="$id-$2-$(sha256sum "made/$id-$1.mp4" | cut -c1-8).mp4"; cp "made/$id-$1.mp4" "site/$name"
    files=$(jq -c --arg file "$name" --arg type "video/mp4; codecs=\"$3\"" '. + [{file: $file, type: $type}]' <<<"$files"); }
  [ ! -f "made/$id-4k.mp4" ] || add 4k 2160 hvc1.1.6.L153.B0
  add 1k 1080 avc1.64002A
  jq -c --arg still "$still" --argjson files "$files" '{id, group, when, name, credit, terms, page, still: $still, files: $files}' <<<"$film"
done < order.txt | jq -s --slurpfile s sources.json '(map(.group) | unique) as $has | {groups: [$s[0].groups[] | select(.id as $i | $has | index($i))], films: .}' > site/films.json
rm -f site/.nojekyll; touch site/.nojekyll; du -sh site; wc -c site/films.json; jq -r '.films[].id' site/films.json
[ "$(jq '.films | length' site/films.json)" -gt 0 ]
