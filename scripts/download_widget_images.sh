#!/usr/bin/env bash
# Downloads the photographic backgrounds for the Jardín, Amanecer Dorado and
# Mar en Calma widget themes straight into the Android drawable folder.
#
# Run this before `flutter build apk` whenever these files are missing or
# need refreshing — they are checked into git like any other drawable, so a
# normal build does not need network access or this script.
#
# Requirements: images stay well under the ~100KB RemoteViews is comfortable
# with (a full-size decoded bitmap sent through a widget host's Binder
# transaction can otherwise fail with a silent "Can't load widget").

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DRAWABLE_DIR="$REPO_ROOT/android/app/src/main/res/drawable"
MAX_BYTES=$((100 * 1024))

download() {
  local name="$1" url="$2"
  local dest="$DRAWABLE_DIR/$name.jpg"
  echo "Downloading $name..."
  curl -sL -o "$dest" "$url"
  local size
  size=$(wc -c < "$dest" | tr -d ' ')
  if [ "$size" -gt "$MAX_BYTES" ]; then
    echo "ERROR: $name.jpg is ${size} bytes, over the ${MAX_BYTES}-byte budget" >&2
    exit 1
  fi
  echo "  -> $dest (${size} bytes)"
}

download widget_bg_jardin "https://images.unsplash.com/photo-1518495973542-4542c06a5843?w=320&q=70"
download widget_bg_amanecer_dorado "https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=320&q=70"
download widget_bg_mar_en_calma "https://images.unsplash.com/photo-1505118380757-91f5f5632de0?w=320&q=70"

echo "Done."
