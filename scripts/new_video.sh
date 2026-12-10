#!/bin/bash
# Start a new video from a style's working example (engine + shots + script), so it renders straight away.
#   bash scripts/new_video.sh <style> <short-name> [--dir <parent>]   → ~/faceless-shorts/<short-name>/
#   bash scripts/new_video.sh --list                                  the styles, one per line, with what each makes
# The first line printed is always the new project's path. The name becomes a safe folder name ("Crack Knuckles!" →
# crack-knuckles). An existing project is never overwritten.
set -eu
. "$(dirname "$0")/_common.sh"

styles() { for d in "$SKILL"/styles/*/; do [ -d "$d/example" ] && basename "$d"; done; }
if [ "${1:-}" = "--list" ]; then
  for s in $(styles); do printf '%-12s %s\n' "$s" "$(head -1 "$SKILL/styles/$s/STYLE.md" 2>/dev/null | sed 's/^# *//')"; done
  exit 0
fi
if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit 0; fi

USAGE="usage: bash scripts/new_video.sh <style> <short-name> [--dir <parent>]   (styles: $(styles | tr '\n' ' '))"
[ $# -ge 2 ] || { echo "$USAGE" >&2; exit 2; }
STYLE="$1"; NAME="$2"; shift 2
PARENT="$PROJECTS"
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) PARENT="$(unixpath "${2:?--dir needs a folder}")"; shift 2 ;;
    *) echo "unknown option $1" >&2; echo "$USAGE" >&2; exit 2 ;;
  esac
done

SRC="$SKILL/styles/$STYLE/example"
[ -d "$SRC" ] || { echo "no style '$STYLE'" >&2; echo "$USAGE" >&2; exit 2; }
SLUG=$(printf '%s' "$NAME" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9_-][^a-z0-9_-]*/-/g' -e 's/^-*//' -e 's/-*$//')
[ -n "$SLUG" ] || { echo "'$NAME' has no letters or digits: pick a name like crack-your-knuckles" >&2; exit 2; }
[ "$SLUG" = "$NAME" ] || echo "(folder name: $SLUG)" >&2

DST="$PARENT/$SLUG"
[ -e "$DST" ] && { echo "$DST already exists: pick another name (nothing was changed)" >&2; exit 2; }
mkdir -p "$PARENT"; cp -R "$SRC" "$DST"; mkdir -p "$DST/renders" "$DST/review"
rm -f "$DST/data/narration.wav" "$DST/data/mix.wav"

echo "$DST"
[ "$OS" = windows ] && echo "Windows path: $(winpath "$DST")"
cat <<EOF
style: $STYLE. Next:
  1. read  $SKILL/styles/$STYLE/STYLE.md   (the look rules + the engine manual)
  2. edit  script.json (the narration: one line per cut) and src/shots.js (one shot per line)
  3. time  $SKILL/scripts/py $SKILL/scripts/voice.py $DST
           $SKILL/scripts/py $SKILL/scripts/words.py $DST
  4. in the project folder:
           node tools/capture.mjs check          (must say CHECK OK)
           node tools/capture.mjs cues  &&  $SKILL/scripts/py tools/mix.py .
           node tools/capture.mjs sheet review/all.jpg 0.5 10     (look at every frame)
           node tools/capture.mjs video renders/$SLUG.mp4
EOF
