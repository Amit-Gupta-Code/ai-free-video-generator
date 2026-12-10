#!/bin/bash
# One-time setup. Safe to re-run. Prints "All set" when everything works (~0.9 GB of free downloads, once).
#   bash scripts/setup.sh             check the tools, build the Python env, download the voice + Whisper models
#   bash scripts/setup.sh --check     only report what is ready and what is missing (installs and downloads nothing)
#   bash scripts/setup.sh --install   also install missing tools with winget (Windows) or Homebrew (macOS)
#   bash scripts/setup.sh --rebuild   delete and rebuild the Python env (after a Python upgrade, or a broken env)
# Windows, from PowerShell or cmd:  scripts\gitbash.cmd scripts/setup.sh   (or double-click setup-windows.cmd)
set -u
. "$(dirname "$0")/_common.sh"

CHECK_ONLY=0; INSTALL=0; REBUILD=0
for a in "$@"; do
  case "$a" in
    --check) CHECK_ONLY=1 ;;
    --install) INSTALL=1 ;;
    --rebuild) REBUILD=1 ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $a   (try: bash scripts/setup.sh --help)" >&2; exit 2 ;;
  esac
done

ready=1; installed_any=0
LOG="$FH/setup.log"; mkdir -p "$FH"; [ $CHECK_ONLY = 1 ] || : > "$LOG"
title "AI Antigravity Video Skill: setup$([ $CHECK_ONLY = 1 ] && echo ' (check only)')"
echo "  skill folder   $(winpath "$SKILL")"
echo "  private env    $(winpath "$FH")"
echo "  system         $OS$([ $IS_WSL = 1 ] && echo ' (WSL)')"
[ $IS_WSL = 1 ] && warn wsl "You are inside WSL. On Windows the skill is meant to run in Git Bash (scripts\\gitbash.cmd)."

# install <tool> with the OS package manager when --install was given; returns 0 if an install ran and succeeded
try_install() {
  [ $INSTALL = 1 ] || return 1
  local id
  case "$OS:$1" in
    windows:node) id=OpenJS.NodeJS.LTS ;; windows:ffmpeg) id=Gyan.FFmpeg ;; windows:python) id=Python.Python.3.12 ;;
    windows:chrome) id=Google.Chrome ;;
    mac:node) id=node ;; mac:ffmpeg) id=ffmpeg ;; mac:python) id=python@3.12 ;; mac:chrome) id=google-chrome ;;
    *) fix "--install can't do this one on $OS without a password; run the command above yourself"; return 1 ;;
  esac
  if [ "$OS" = windows ]; then
    command -v winget >/dev/null 2>&1 || { fix "winget not found (it comes with Windows 10/11 'App Installer' from the Microsoft Store)"; return 1; }
    echo "          installing $id with winget (a Windows permission prompt may appear)..."
    winget install -e --id "$id" --accept-package-agreements --accept-source-agreements </dev/null || return 1
  else
    command -v brew >/dev/null 2>&1 || { fix "Homebrew not found: install it from https://brew.sh first"; return 1; }
    echo "          installing $id with Homebrew..."
    if [ "$1" = chrome ]; then brew install --cask "$id" || return 1; else brew install "$id" || return 1; fi
  fi
  installed_any=1; refresh_path; return 0
}

# ---------- 1. Node.js ----------
step 1/6 "Node.js 22 or newer: runs the renderer"
node_ok() { local v; v=$(node -v 2>/dev/null | sed 's/^v//' | cut -d. -f1); [ -n "$v" ] && [ "$v" -ge 22 ] 2>/dev/null; }
if node_ok || { try_install node && node_ok; }; then ok node "$(node -v)"
else
  if command -v node >/dev/null 2>&1; then bad node "too old ($(node -v)); need version 22 or newer"; else bad node "not found"; fi
  fix "$(how_to_get node)"; ready=0
fi

# ---------- 2. ffmpeg ----------
step 2/6 "ffmpeg + ffprobe: encode the video and audio"
ff_ok() { command -v ffmpeg >/dev/null 2>&1 && command -v ffprobe >/dev/null 2>&1; }
if ff_ok || { try_install ffmpeg && ff_ok; }; then ok ffmpeg "$(ffmpeg -version 2>/dev/null | head -1 | cut -d' ' -f3)"
else bad ffmpeg "not found (both ffmpeg and ffprobe are needed)"; fix "$(how_to_get ffmpeg)"; ready=0; fi

# ---------- 3. Browser ----------
step 3/6 "Chrome, Chromium or Edge: draws every frame (headless, in the background)"
CH="$(find_chrome)" || CH=""
if [ -z "$CH" ] && try_install chrome; then CH="$(find_chrome)" || CH=""; fi
if [ -n "$CH" ]; then ok browser "$(winpath "$CH")"
else bad browser "no Chrome, Chromium or Edge found"; fix "$(how_to_get chrome)"; fix "or point to one: export CHROME=/path/to/chrome"; ready=0; fi

# ---------- 4. Python ----------
step 4/6 "Python 3.10 or newer: the voice, word timing and sound"
PYBIN="$(find_python)" || PYBIN=""
if [ -z "$PYBIN" ] && try_install python; then PYBIN="$(find_python)" || PYBIN=""; fi
PYV=""; [ -n "$PYBIN" ] && PYV=$($PYBIN -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])' 2>/dev/null)
if [ -n "$PYBIN" ]; then
  ok python "$PYV ($PYBIN)"
  case "$PYV" in 3.1[4-9].*) warn python "$PYV is newer than tested; if the env step fails, install Python 3.12 and re-run with --rebuild" ;; esac
elif [ -n "$(venv_python)" ]; then warn python "no system Python found, but the private env exists; using it"
else bad python "not found"; fix "$(how_to_get python)"; ready=0; fi

# ---------- 5. Private Python env ----------
step 5/6 "Private Python env: numpy, scipy, kokoro-onnx, faster-whisper (in $(winpath "$VENV"))"
IMPORTS="import numpy, scipy, kokoro_onnx, faster_whisper"
PKGS="numpy scipy kokoro-onnx faster-whisper"
PY="$(venv_python)"; ENV_OK=0
if [ -n "$PY" ] && ! "$PY" -c "import sys" >/dev/null 2>&1; then
  warn env "the env is broken (Python was moved or upgraded); rebuilding it"; [ $CHECK_ONLY = 1 ] || REBUILD=1
fi
if [ $REBUILD = 1 ] && [ $CHECK_ONLY = 0 ] && [ -d "$VENV" ]; then echo "          deleting $VENV"; rm -rf "$VENV"; PY=""; fi
if [ $CHECK_ONLY = 1 ]; then
  if [ -n "$PY" ] && "$PY" -c "$IMPORTS" >/dev/null 2>&1; then ok env "ready"; ENV_OK=1
  else bad env "not built yet (setup.sh builds it)"; ready=0; fi
else
  if [ -z "$PY" ] && { [ -n "$PYBIN" ] || command -v uv >/dev/null 2>&1; }; then
    echo "          building the env (first time only)..."
    if command -v uv >/dev/null 2>&1; then { uv venv --python 3.12 "$VENV" || uv venv "$VENV"; } >>"$LOG" 2>&1
    else $PYBIN -m venv "$VENV" >>"$LOG" 2>&1; fi
    PY="$(venv_python)"
  fi
  if [ -n "$PY" ]; then
    if ! "$PY" -c "$IMPORTS" >/dev/null 2>&1; then
      echo "          installing $PKGS (a few minutes the first time)..."
      if command -v uv >/dev/null 2>&1; then uv pip install --python "$PY" $PKGS >>"$LOG" 2>&1
      else { "$PY" -m pip install --upgrade pip && "$PY" -m pip install $PKGS; } >>"$LOG" 2>&1; fi
    fi
    if "$PY" -c "$IMPORTS" >/dev/null 2>&1; then ok env "ready ($("$PY" -c 'import sys; print("Python %d.%d" % sys.version_info[:2])'))"; ENV_OK=1
    else
      bad env "package install failed. Last lines of $(winpath "$LOG"):"; tail -n 8 "$LOG" | sed 's/^/            /'
      fix "check the internet connection and re-run; if it keeps failing: bash scripts/setup.sh --rebuild"; ready=0
    fi
  else bad env "could not create it (no Python 3.10+)"; ready=0; fi
fi

# ---------- 6. Models ----------
step 6/6 "Voice + word-timing models (free, local, downloaded once)"
KOK="$FH/kokoro"
kok_ok() { [ -s "$KOK/kokoro-v1.0.onnx" ] && [ -s "$KOK/voices-v1.0.bin" ] && [ "$(wc -c < "$KOK/kokoro-v1.0.onnx")" -gt 1000000 ]; }
WCHECK="from faster_whisper import download_model; download_model('small.en', local_files_only=True)"
if [ $ENV_OK = 0 ]; then
  bad models "waiting for the Python env (step 5)"; ready=0
elif [ $CHECK_ONLY = 1 ]; then
  if kok_ok; then ok voice "Kokoro ($(winpath "$KOK"))"; else bad voice "Kokoro not downloaded yet (~340 MB)"; ready=0; fi
  if "$PY" -c "$WCHECK" >/dev/null 2>&1; then ok whisper "small.en"; else bad whisper "not downloaded yet (~0.5 GB)"; ready=0; fi
else
  if ! kok_ok || ! "$PY" -c "$WCHECK" >/dev/null 2>&1; then
    free_kb=$(df -Pk "$FH" 2>/dev/null | awk 'NR==2 {print $4}')
    [ -n "$free_kb" ] && [ "$free_kb" -lt 2000000 ] 2>/dev/null && warn disk "only $((free_kb / 1024)) MB free; the models need ~1 GB"
  fi
  if kok_ok || "$PY" "$SKILL/scripts/voice.py" --download; then ok voice "Kokoro ($(winpath "$KOK"))"
  else bad voice "download failed: check the internet connection and re-run setup.sh"; ready=0; fi
  if "$PY" -c "$WCHECK" >/dev/null 2>&1; then ok whisper "small.en"
  else
    echo "          downloading Whisper small.en (~0.5 GB, once)..."
    if HF_HUB_DISABLE_SYMLINKS_WARNING=1 "$PY" -c "from faster_whisper import WhisperModel; WhisperModel('small.en', device='cpu', compute_type='int8')"
    then ok whisper "small.en"
    else bad whisper "download failed: re-run setup.sh (words.py still works without it, a little less exact)"; ready=0; fi
  fi
fi

chmod +x "$SKILL"/scripts/*.sh "$SKILL"/scripts/py 2>/dev/null

echo
if [ $ready = 1 ]; then
  echo "${C_G}${C_B}All set${C_N}"
  if [ $CHECK_ONLY = 0 ]; then
    echo "Next: prove it works on this computer (3-5 min):  bash scripts/selftest.sh"
    [ "$OS" = windows ] && echo "      from PowerShell or cmd:                        scripts\\gitbash.cmd scripts/selftest.sh"
  fi
  [ $installed_any = 1 ] && echo "New tools were installed: restart Antigravity (and any open terminals) so they see them."
  exit 0
fi
if [ $CHECK_ONLY = 1 ]; then echo "Not ready yet. Run setup without --check to build the env and download the models."
else
  echo "${C_R}Not finished.${C_N} Fix the items marked MISSING above (the -> lines say how), then run setup.sh again."
  [ "$OS" != linux ] && [ $INSTALL = 0 ] && echo "Tip: bash scripts/setup.sh --install  installs the missing tools for you."
  [ $installed_any = 1 ] && echo "Tools were just installed: close this terminal, open a new one, and run setup.sh again."
fi
exit 1
