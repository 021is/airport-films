#!/usr/bin/env bash
# list.sh: the site: every film that was made, and films.json, which names them for the Airport. File names are bare:
# the Airport puts this site's address before them itself. Each carries a piece of its checksum, so a new cut is a new name.
set -euo pipefail
mkdir -p site && cp made/*-strip.jpg README.md site/
jq -c '.films[]' sources.json | while read -r film; do
  id=$(jq -r .id <<<"$film")
  [ -f "made/$id-4k.mp4" ] && [ -f "made/$id-2k.mp4" ] || continue
  big="$id-2160-$(sha256sum "made/$id-4k.mp4" | cut -c1-8).mp4" small="$id-1440-$(sha256sum "made/$id-2k.mp4" | cut -c1-8).mp4"
  still="$id-$(sha256sum "made/$id.webp" | cut -c1-8).webp"
  cp "made/$id-4k.mp4" "site/$big" && cp "made/$id-2k.mp4" "site/$small" && cp "made/$id.webp" "site/$still"
  jq -c --arg big "$big" --arg small "$small" --arg still "$still" \
    '{id, group, when, name, credit, terms, page, still: $still,
      files: [{file: $big, type: "video/mp4; codecs=\"hvc1.1.6.L153.B0\""}, {file: $small, type: "video/mp4; codecs=\"avc1.640033\""}]}' <<<"$film"
done | jq -s --slurpfile s sources.json '{groups: $s[0].groups, films: .}' > site/films.json
rm -f site/.nojekyll; touch site/.nojekyll; du -sh site; wc -c site/films.json; jq -r '.films[].id' site/films.json
