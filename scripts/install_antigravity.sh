#!/bin/bash
# Copies this skill to where Google Antigravity finds skills. Safe to re-run.
#   bash scripts/install_antigravity.sh                       global, for every workspace: ~/.gemini/config/skills/<name>
#   bash scripts/install_antigravity.sh --workspace <folder>  only one project:            <folder>/.agents/skills/<name>
#   bash scripts/install_antigravity.sh --update              refresh an existing copy with the files from this one
# Windows, from PowerShell or cmd:  scripts\gitbash.cmd scripts/install_antigravity.sh
# Not needed if you cloned the repo straight into one of those folders.
set -eu
. "$(dirname "$0")/_common.sh"

NAME=$(sed -n 's/^name: *//p' "$SKILL/SKILL.md" | head -1 | tr -d '\r'); NAME=${NAME:-ai-antigravity-video-skill}
ROOT_DIR="$HOME/.gemini/config/skills"; WHERE="global (every workspace)"; UPDATE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --workspace) W="$(unixpath "${2:?--workspace needs a project folder}")"
                 [ -d "$W" ] || { echo "no such folder: $W" >&2; exit 2; }
                 ROOT_DIR="$(cd "$W" && pwd)/.agents/skills"; WHERE="workspace $(winpath "$(cd "$W" && pwd)")"; shift 2 ;;
    --update) UPDATE=1; shift ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1   (try --help)" >&2; exit 2 ;;
  esac
done
DST="$ROOT_DIR/$NAME"
same_dir() { [ -d "$1" ] && [ -d "$2" ] && [ "$(cd "$1" && pwd -P)" = "$(cd "$2" && pwd -P)" ]; }

title "Install '$NAME' for Antigravity: $WHERE"
if same_dir "$SKILL" "$DST"; then
  ok skill "already installed here: $(winpath "$DST")"
elif [ -e "$DST" ] && [ $UPDATE = 0 ]; then
  warn skill "$(winpath "$DST") already exists; nothing was changed"
  if [ -d "$DST/.git" ]; then fix "it's a git clone: update it with  git -C \"$DST\" pull"
  else fix "to overwrite its files with this copy:  bash scripts/install_antigravity.sh --update$([ "$WHERE" = "global (every workspace)" ] || echo " --workspace <folder>")"; fi
  exit 1
else
  [ -d "$DST/.git" ] && warn skill "the target is a git clone; 'git -C \"$DST\" pull' is the cleaner way to update it"
  mkdir -p "$DST"
  tar -C "$SKILL" --exclude=.git --exclude=node_modules --exclude=__pycache__ -cf - . | tar -C "$DST" -xf -
  chmod +x "$DST"/scripts/*.sh "$DST"/scripts/py 2>/dev/null || true
  ok skill "$([ $UPDATE = 1 ] && echo updated || echo copied) to $(winpath "$DST")"
fi

LEGACY="$HOME/.gemini/antigravity/skills/$NAME"
if [ -d "$LEGACY" ] && ! same_dir "$LEGACY" "$DST"; then
  warn old-copy "another copy is in the legacy folder $(winpath "$LEGACY")"
  fix "remove it (or keep only one) so Antigravity doesn't see two skills with the same name"
fi

if [ "$OS" = windows ]; then SETUP="\"$(winpath "$DST")\\scripts\\gitbash.cmd\" \"$DST/scripts/setup.sh\""; else SETUP="bash \"$DST/scripts/setup.sh\""; fi
cat <<EOF

Next:
  1. Set up the tools once per computer (skip if setup.sh already printed "All set"):
       $SETUP
  2. Restart Antigravity, or start a new conversation (Antigravity CLI: /skills reload).
  3. Ask the agent, for example:
       Make a Deep Dive 3D short: what happens if you crack your knuckles?
     or call the skill by name: /$NAME
EOF
