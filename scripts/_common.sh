# Shared helpers for the skill's shell scripts. Sourced (". scripts/_common.sh"), never run on its own.
# Works in bash 3.2+ (macOS), Linux bash and Git Bash on Windows.

SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FH="${FACELESS_HOME:-$HOME/.faceless-shorts}"       # private Python env + voice model live here
VENV="$FH/venv"
PROJECTS="$HOME/faceless-shorts"                    # video projects live here
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
export PYTHONUTF8=1 PYTHONIOENCODING=utf-8          # Windows Python otherwise reads/prints cp1252

case "$(uname -s 2>/dev/null)" in
  Darwin) OS=mac ;;
  MINGW*|MSYS*|CYGWIN*) OS=windows ;;
  *) OS=linux ;;
esac
IS_WSL=0; [ "$OS" = linux ] && grep -qi microsoft /proc/version 2>/dev/null && IS_WSL=1

# Windows path for a Git Bash path (/c/Users/you → C:\Users\you); unchanged elsewhere
winpath() { if [ "$OS" = windows ] && command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else printf '%s\n' "$1"; fi; }
unixpath() { if [ "$OS" = windows ] && [ -n "$1" ] && command -v cygpath >/dev/null 2>&1; then cygpath -u "$1"; else printf '%s\n' "$1"; fi; }

# On Windows, add the folders that winget / the official installers use, so a tool installed a moment ago is found
# without reopening the terminal. Called again after every install.
refresh_path() {
  [ "$OS" = windows ] || { hash -r; return 0; }
  local d lad pf
  lad="$(unixpath "${LOCALAPPDATA:-}")"; pf="$(unixpath "${PROGRAMFILES:-C:\\Program Files}")"
  for d in "$pf/nodejs" "$pf/Git/bin" "$pf/WinGet/Links" "$lad/Microsoft/WinGet/Links" "$lad/Programs/Python/Launcher" \
           "$lad/Programs/Python/Python312" "$lad/Programs/Python/Python311" "$lad/Programs/Python/Python313" \
           "$lad/Programs/Python/Python310" "/c/ffmpeg/bin"; do
    [ -d "$d" ] && case ":$PATH:" in *":$d:"*) ;; *) PATH="$PATH:$d" ;; esac
  done
  export PATH; hash -r
}
refresh_path

# ---------- output (colour only on a terminal, never with NO_COLOR) ----------
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_B=$'\033[1m'; C_G=$'\033[32m'; C_Y=$'\033[33m'; C_R=$'\033[31m'; C_D=$'\033[2m'; C_N=$'\033[0m'
else C_B=; C_G=; C_Y=; C_R=; C_D=; C_N=; fi
title() { printf '\n%s%s%s\n' "$C_B" "$1" "$C_N"; }
step()  { printf '\n%s[%s]%s %s\n' "$C_B" "$1" "$C_N" "$2"; }
ok()    { printf '  %sOK%s      %-11s %s\n' "$C_G" "$C_N" "$1" "$2"; }
warn()  { printf '  %sWARN%s    %-11s %s\n' "$C_Y" "$C_N" "$1" "$2"; }
bad()   { printf '  %sMISSING%s %-11s %s\n' "$C_R" "$C_N" "$1" "$2"; }
fix()   { printf '          %s->%s %s\n' "$C_D" "$C_N" "$1"; }
fmt_s() { local s=$1; if [ "$s" -ge 60 ]; then printf '%dm %02ds' $((s / 60)) $((s % 60)); else printf '%ds' "$s"; fi; }

# ---------- finding things ----------
# A Chrome-family browser for headless rendering. Microsoft Edge counts (it ships with Windows).
find_chrome() {
  local p _pf _pf86 _lad
  set -- "${CHROME:-}"
  case "$OS" in
    mac) set -- "$@" "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
           "$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
           "/Applications/Chromium.app/Contents/MacOS/Chromium" "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" ;;
    windows)
      _pf="$(unixpath "${PROGRAMFILES:-C:\\Program Files}")"; _pf86="$(unixpath "$(printenv 'ProgramFiles(x86)' || echo 'C:\Program Files (x86)')")"
      _lad="$(unixpath "${LOCALAPPDATA:-}")"
      set -- "$@" "$_pf/Google/Chrome/Application/chrome.exe" "$_pf86/Google/Chrome/Application/chrome.exe" \
           "$_lad/Google/Chrome/Application/chrome.exe" "$_pf86/Microsoft/Edge/Application/msedge.exe" \
           "$_pf/Microsoft/Edge/Application/msedge.exe" ;;
    *) for p in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge microsoft-edge-stable; do
         command -v "$p" >/dev/null 2>&1 && set -- "$@" "$(command -v "$p")"
       done
       set -- "$@" /usr/bin/google-chrome /usr/bin/chromium /snap/bin/chromium ;;
  esac
  for p in "$@"; do [ -n "$p" ] && [ -x "$p" ] && { printf '%s\n' "$p"; return 0; }; done
  return 1
}

# A command that runs Python 3.10+. Prefers 3.12 / 3.11 (every package has wheels for them). Skips the Windows Store
# "python3" stub, which only prints an error.
find_python() {
  local p
  for p in python3.12 python3.11 "py -3.12" "py -3.11" python3.13 "py -3.13" python3.10 "py -3.10" python3 python "py -3"; do
    $p -c "import sys; assert sys.version_info[:2] >= (3, 10)" >/dev/null 2>&1 && { printf '%s\n' "$p"; return 0; }
  done
  return 1
}

venv_python() { if [ -x "$VENV/bin/python" ]; then echo "$VENV/bin/python"; elif [ -x "$VENV/Scripts/python.exe" ]; then echo "$VENV/Scripts/python.exe"; fi; }

# How to install a missing tool on this computer (one line, free and official).
how_to_get() {
  case "$OS:$1" in
    windows:node)   echo "winget install -e --id OpenJS.NodeJS.LTS   (or the LTS installer from https://nodejs.org)" ;;
    windows:ffmpeg) echo "winget install -e --id Gyan.FFmpeg   (adds ffmpeg + ffprobe to PATH)" ;;
    windows:chrome) echo "Microsoft Edge works and is built into Windows; or: winget install -e --id Google.Chrome" ;;
    windows:python) echo "winget install -e --id Python.Python.3.12   (or https://www.python.org/downloads/)" ;;
    mac:node)       echo "brew install node   (or the installer from https://nodejs.org)" ;;
    mac:ffmpeg)     echo "brew install ffmpeg" ;;
    mac:chrome)     echo "brew install --cask google-chrome   (or https://www.google.com/chrome/)" ;;
    mac:python)     echo "brew install python@3.12   (or https://www.python.org/downloads/)" ;;
    linux:node)     echo "Node.js 22+ from https://nodejs.org/en/download (distro packages are often too old; nvm works too)" ;;
    linux:ffmpeg)   echo "sudo apt install ffmpeg   (Fedora: sudo dnf install ffmpeg)" ;;
    linux:chrome)   echo "Google Chrome from https://www.google.com/chrome/   (Debian: sudo apt install chromium; avoid the Ubuntu snap)" ;;
    linux:python)   echo "sudo apt install python3 python3-venv" ;;
  esac
}
