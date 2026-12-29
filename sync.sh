#!/usr/bin/env bash
set -e

# Your 27 selected providers in exact display order
KEEP=(
  "4khdhub"
  "hdhub4u"
  "drive"
  "uhd"
  "showbox"
  "vega"
  "mod"
  "cncverse"
  "luxMovies"
  "topmovies"
  "autoEmbed"
  "1flex"
  "extraflix"
  "kmMovies"
  "zeefliz"
  "movies4u"
  "movieBoxWeb"
  "castle"
  "movielinkdb"
  "katmovies"
  "1cinevood"
  "internetArchive"
  "netflixMirror"
  "disneyMirror"
  "primeMirror"
  "mxplayer"
  "liveTv"
)

echo "Fetching latest changes from Zenda-Cross/vega-providers..."
git fetch upstream main

# Sync the 4 essential root files (package.json and package-lock.json are intentionally skipped)
ROOT_FILES=(
  "urls.json"
  "build-bundled.js"
  "provider-build-metadata.js"
  "tsconfig.json"
)
for rf in "${ROOT_FILES[@]}"; do
  git checkout upstream/main -- "$rf" 2>/dev/null || true
done

# Sync extractors folder and all top-level .ts helper files inside providers/ (existing + newly added)
git checkout upstream/main -- "providers/extractors" 2>/dev/null || true
for f in $(git ls-tree --name-only upstream/main providers/ | grep '\.ts$'); do
  git checkout upstream/main -- "$f" 2>/dev/null || true
done

# Download upstream manifest to temporary file (uses ./ instead of /tmp for Termux compatibility)
git show upstream/main:manifest.json > ./upstream_manifest.json

# Preserve any custom providers you added that are NOT in KEEP
KEEP_JSON=$(printf '%s\n' "${KEEP[@]}" | jq -R . | jq -s .)
if [ -f manifest.json ]; then
  CUSTOM=$(jq --argjson keep "$KEEP_JSON" 'map(select(.value as $v | ($keep | index($v)) == null))' manifest.json)
else
  CUSTOM="[]"
fi

# Build new manifest.json in exact KEEP order
echo "[]" > ./ordered_manifest.json

for p in "${KEEP[@]}"; do
  echo "Syncing provider: $p"
  git checkout upstream/main -- "providers/$p"
  ENTRY=$(jq --arg v "$p" '.[] | select(.value == $v)' ./upstream_manifest.json)
  if [ -n "$ENTRY" ]; then
    jq --argjson entry "$ENTRY" '. + [$entry]' ./ordered_manifest.json > ./ordered_tmp.json && mv ./ordered_tmp.json ./ordered_manifest.json
  fi
done

# Append custom providers at the end (if any) and save manifest.json
jq --argjson custom "$CUSTOM" '. + $custom' ./ordered_manifest.json > manifest.json
rm -f ./upstream_manifest.json ./ordered_manifest.json

echo "Building providers..."
npm run build

echo "Done! Check 'manifest.json' and 'dist/'."
