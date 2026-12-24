#!/usr/bin/env bash
# list.sh: the site: every film that was made, and films.json, which names them for the Airport. File names are bare:
# the Airport puts this site's address before them itself. Each carries a piece of its checksum, so a new cut is a new name.
set -euo pipefail
mkdir -p site && cp made/*-strip.jpg README.md site/
jq -c '.films[]' sources.json | while read -r film; do
  id=$(jq -r .id <<<"$film")
  big=4k height=2160 level=L153; [ -f "made/$id-hd.mp4" ] && big=hd height=1080 level=L123
  [ -f "made/$id-$big.mp4" ] && [ -f "made/$id-1k.mp4" ] || continue
  # A film that stutters is not shown: more than one whole picture is a jerk, one picture in ten that stands still a frozen film.
  whole=$(ffprobe -v error -select_streams v -show_entries packet=flags -of csv=p=0 "made/$id-1k.mp4" | grep -c K)
  still=$(sed -E 's/.*tenth ([0-9.]+), middle ([0-9.]+).*/\1 \2/' "made/$id.txt" | awk '{print ($1 < $2 / 10) ? "yes" : "no"}')
  if [ "$whole" != 1 ] || [ "$still" = yes ]; then echo "::error::$id stutters: $whole whole pictures, frozen: $still"; continue; fi
  still="$id-$(sha256sum "made/$id.webp" | cut -c1-8).webp"
  best="$id-$height-$(sha256sum "made/$id-$big.mp4" | cut -c1-8).mp4" plain="$id-1080-$(sha256sum "made/$id-1k.mp4" | cut -c1-8).mp4"
  cp "made/$id-$big.mp4" "site/$best" && cp "made/$id-1k.mp4" "site/$plain" && cp "made/$id.webp" "site/$still"
  jq -c --arg best "$best" --arg plain "$plain" --arg still "$still" --arg level "$level" \
    '{id, group, when, name, credit, terms, page, still: $still,
      files: [{file: $best, type: "video/mp4; codecs=\"hvc1.1.6.\($level).B0\""}, {file: $plain, type: "video/mp4; codecs=\"avc1.64002A\""}]}' <<<"$film"
done | jq -s --slurpfile s sources.json '(map(.group) | unique) as $has | {groups: [$s[0].groups[] | select(.id as $i | $has | index($i))], films: .}' > site/films.json
rm -f site/.nojekyll; touch site/.nojekyll; du -sh site; wc -c site/films.json; jq -r '.films[].id' site/films.json
[ "$(jq '.films | length' site/films.json)" -gt 0 ]
# GitHub Pages serves 1 GB a site at the most.
[ "$(du -sm site | cut -f1)" -lt 1000 ] || { echo "::error::the site is larger than 1 GB"; exit 1; }
