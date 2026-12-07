#!/usr/bin/env bash
# Downloads Tabler icons and generates template image sets. A "filled:" prefix takes the filled variant.
# Usage: scripts/fetch-tabler-icons.sh
set -euo pipefail

# jsdelivr's @<exact-version> npm URLs are immutable once published, so pinning VERSION without a
# checksum is safe: the same version always resolves to the same bytes. There is no vendored hash
# to compare against, but the fetched SVGs and LICENSE are committed to the repo, so bumping
# VERSION is reviewable as an ordinary diff of what changed.
VERSION="3.46.0"
BASE="https://cdn.jsdelivr.net/npm/@tabler/icons@${VERSION}/icons"
DEST="$(cd "$(dirname "$0")/.." && pwd)/Ava/Assets.xcassets/Icons"

ICONS=(
  arrow-back-up arrows-horizontal bolt chevron-down chevron-right clock copy crop eye file-export
  folder folder-open movie photo repeat stack-2 filled:player-pause filled:player-play
)

tmp_download=""
# cleanup removes the temporary download file when it exists.
cleanup() {
  if [[ -n "$tmp_download" && -f "$tmp_download" ]]; then
    rm -f "$tmp_download"
  fi
}
trap cleanup EXIT

mkdir -p "$DEST"
tmp_download="$(mktemp)"
curl -fsSL "https://cdn.jsdelivr.net/npm/@tabler/icons@${VERSION}/LICENSE" -o "$tmp_download"
mv "$tmp_download" "$DEST/TABLER-LICENSE"
tmp_download=""

for entry in "${ICONS[@]}"; do
  if [[ "$entry" == filled:* ]]; then
    style="filled"
    source="${entry#filled:}"
    name="${source}-filled"
  else
    style="outline"
    source="$entry"
    name="$entry"
  fi
  imageset_dir="$DEST/${name}.imageset"
  mkdir -p "$imageset_dir"
  tmp_download="$(mktemp)"
  curl -fsSL "$BASE/${style}/${source}.svg" -o "$tmp_download"
  # The design guidelines draw Tabler at stroke 1.75; the package ships 2.
  sed 's/stroke-width="2"/stroke-width="1.75"/' "$tmp_download" > "$imageset_dir/${name}.svg"
  rm "$tmp_download"
  tmp_download=""
  cat > "$imageset_dir/Contents.json" <<JSON
{
  "images" : [
    {
      "filename" : "${name}.svg",
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "preserves-vector-data" : true,
    "template-rendering-intent" : "template"
  }
}
JSON
done

cat > "$DEST/Contents.json" <<'JSON'
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "provides-namespace" : false
  }
}
JSON

echo "Generated ${#ICONS[@]} image sets in $DEST"
