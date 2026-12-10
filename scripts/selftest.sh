#!/bin/bash
# Proves the whole pipeline on this computer. For each style it copies the example video, then runs
# voice -> word timing -> check -> sound cues -> mix -> contact sheet -> a 4 s clip with sound. Prints SELFTEST PASSED.
#   bash scripts/selftest.sh                        every style (~10 min with a graphics card, longer without)
#   bash scripts/selftest.sh inside-out             only the styles you name (inside-out is the quickest first test)
#   bash scripts/selftest.sh --no-voice             skip Kokoro/Whisper (estimated timing), e.g. before setup has finished
# Results: ~/faceless-shorts/_selftest/<style>/ (review/all.jpg = contact sheet, renders/selftest.mp4 = clip, <style>.log).
# Windows, from PowerShell or cmd:  scripts\gitbash.cmd scripts/selftest.sh
set -u
. "$(dirname "$0")/_common.sh"
PY="$SKILL/scripts/py"

VOICE=1; STYLES=""
ALL=$(for d in "$SKILL"/styles/*/; do [ -d "$d/example" ] && basename "$d"; done)
for a in "$@"; do
  case "$a" in
    --no-voice) VOICE=0 ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option: $a   (try --help)" >&2; exit 2 ;;
    *) [ -d "$SKILL/styles/$a/example" ] || { echo "no style '$a'. Styles: $(echo $ALL)" >&2; exit 2; }
       STYLES="$STYLES $a" ;;
  esac
done
[ -n "$STYLES" ] || STYLES=$ALL

# ---------- pre-flight: fail in one second, not after a minute ----------
pre=1
command -v node >/dev/null 2>&1 || { bad node "not found"; pre=0; }
command -v ffmpeg >/dev/null 2>&1 || { bad ffmpeg "not found"; pre=0; }
find_chrome >/dev/null || { bad browser "no Chrome, Chromium or Edge found"; pre=0; }
if [ $VOICE = 1 ]; then
  { [ -n "$(venv_python)" ] && [ -s "$FH/kokoro/kokoro-v1.0.onnx" ]; } || { bad voice "the Python env or the voice model isn't ready"; pre=0; }
fi
if [ $pre = 0 ]; then
  echo "Run the setup first: bash scripts/setup.sh$([ $VOICE = 1 ] && echo '   (or test without the voice: --no-voice)')"
  exit 1
fi

T="$PROJECTS/_selftest"; rm -rf "$T"; mkdir -p "$T"
set -- $STYLES; n=$#; k=0; fail=0; t0=$(date +%s); passed=""
title "Self-test: $n style(s)$([ $VOICE = 0 ] && echo ', no voice')"
echo "  output: $(winpath "$T")"
exec 3>&1                                                   # stage names go to the screen, details to the log
for s in $STYLES; do
  k=$((k + 1)); P="$T/$s"; LOG="$T/$s.log"; t1=$(date +%s)
  printf '  [%d/%d] %-12s ' "$k" "$n" "$s"
  if ! bash "$SKILL/scripts/new_video.sh" "$s" "$s" --dir "$T" > "$LOG" 2>&1; then
    printf '%sFAILED%s to create the project\n' "$C_R" "$C_N"; tail -n 5 "$LOG" | sed 's/^/        /'; fail=1; continue
  fi
  (
    cd "$P" || exit 1
    st() { printf '%s ' "$1" >&3; echo "== $1"; }
    if [ $VOICE = 1 ]; then
      st voice; "$PY" "$SKILL/scripts/voice.py" . || exit 1
      st words; "$PY" "$SKILL/scripts/words.py" . || exit 1
    else st timing; "$PY" "$SKILL/scripts/estimate.py" . || exit 1; fi
    st check; node tools/capture.mjs check > review/check.txt 2>&1; cat review/check.txt; grep -q "CHECK OK" review/check.txt || exit 1
    st mix;   { node tools/capture.mjs cues && "$PY" tools/mix.py .; } || exit 1
    st sheet; node tools/capture.mjs sheet review/all.jpg 1 8 || exit 1
    st clip;  node tools/capture.mjs video renders/selftest.mp4 2 6 --draft || exit 1
  ) >> "$LOG" 2>&1
  M="$P/renders/selftest.mp4"; took=$(fmt_s $(( $(date +%s) - t1 )))
  if [ -f "$M" ]; then
    A=$(ffmpeg -v info -i "$M" -af volumedetect -vn -f null - 2>&1 | awk '/mean_volume/ {printf "%d", $5}')
    if [ "${A:--99}" -gt -50 ]; then printf '%sok%s (%s)\n' "$C_G" "$C_N" "$took"; passed="$passed $s"
    else printf '%sFAILED%s: the clip is silent (%s dB)\n' "$C_R" "$C_N" "$A"; fail=1; fi
  else
    printf '%sFAILED%s (%s). Last lines of the log:\n' "$C_R" "$C_N" "$took"
    tail -n 12 "$LOG" | sed 's/^/        /'; echo "        full log: $(winpath "$LOG")"; fail=1
  fi
done

if [ -n "$passed" ]; then
  echo; echo "  Look at these before trusting the setup:"
  for s in $passed; do
    echo "    $s"
    echo "      sheet  $(winpath "$T/$s/review/all.jpg")"
    echo "      clip   $(winpath "$T/$s/renders/selftest.mp4")"
  done
fi
echo
total=$(fmt_s $(( $(date +%s) - t0 )))
if [ $fail = 0 ]; then echo "${C_G}${C_B}SELFTEST PASSED${C_N} ($n style(s), $total)"; exit 0; fi
echo "${C_R}SELFTEST FAILED${C_N} ($total). Logs: $(winpath "$T")"
echo "Common fixes: run bash scripts/setup.sh again · 3D styles without a graphics card: see 'Slow or failing 3D renders' in README.md"
exit 1
