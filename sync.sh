#!/bin/bash
set -e

# Exact case-sensitive names in your preferred order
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

# Sync shared helper files/extractors required for building
SHARED=(
  "extractors"
  "aniskip.ts"
  "formatSeasonLinks.ts"
  "getBaseUrl.ts"
  "getCinemetaMeta.ts"
  "headers.ts"
  "hlsDownloadOptions.ts"
  "netMirrorCommon.ts"
  "providerContext.ts"
  "providerErrors.ts"
  "theintrodb.ts"
  "tracking.ts"
  "types.ts"
)

for s in "${SHARED[@]}"; do
  git checkout upstream/main -- "providers/$s" 2>/dev/null || true
done

# Grab upstream manifest.json
git show upstream/main:manifest.json > ./upstream_manifest.json

# Keep any custom providers already in your local manifest.json that are NOT in KEEP
KEEP_JSON=$(printf '%s\n' "${KEEP[@]}" | jq -R . | jq -s .)
if [ -f manifest.json ]; then
  CUSTOM=$(jq --argjson keep "$KEEP_JSON" '[.[] | select(.value as $v | $keep | index($v) | not)]' manifest.json)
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
    jq --argjson entry "$ENTRY" '. + [$entry]' ./ordered_manifest.json > ./tmp_m.json && mv ./tmp_m.json ./ordered_manifest.json
  fi
done

# Append your custom providers at the end (if any)
jq --argjson custom "$CUSTOM" '. + $custom' ./ordered_manifest.json > manifest.json
rm -f ./upstream_manifest.json ./ordered_manifest.json

echo "Building providers..."
npm run build

echo "Done! Check 'manifest.json' and 'dist/'."
