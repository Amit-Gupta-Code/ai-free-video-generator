@echo off
rem Double-click me on Windows. Sets up everything the skill needs (Git Bash, Node.js, ffmpeg, the Python env and the
rem voice models), then offers to run the self-test. Safe to run again any time.
rem The same thing from a terminal:  scripts\gitbash.cmd scripts/setup.sh
title AI Antigravity Video Skill - setup
cd /d "%~dp0"
echo.
echo   AI Antigravity Video Skill - Windows setup
echo   ==========================================
echo.

call scripts\gitbash.cmd -c "exit 0" 2>nul
if not errorlevel 9009 goto havegit
echo   Git for Windows is needed first: it brings Git Bash, which runs the setup scripts.
where winget >nul 2>nul
if errorlevel 1 goto manualgit
choice /c YN /m "  Install Git for Windows now with winget"
if errorlevel 2 goto manualgit
winget install -e --id Git.Git --accept-package-agreements --accept-source-agreements
call scripts\gitbash.cmd -c "exit 0" 2>nul
if not errorlevel 9009 goto havegit
:manualgit
echo   Install Git from https://git-scm.com/download/win and then double-click this file again.
goto end

:havegit
set "OPT="
choice /c YN /m "  If Node.js, ffmpeg or Python is missing, install it automatically with winget"
if not errorlevel 2 set "OPT=--install"
call scripts\gitbash.cmd scripts/setup.sh %OPT%
if errorlevel 1 goto failed
echo.
choice /c YN /m "  Run the self-test now? It renders a short clip in every style, about 3-5 minutes"
if errorlevel 2 goto later
call scripts\gitbash.cmd scripts/selftest.sh
goto end

:later
echo   Run it any time:  scripts\gitbash.cmd scripts/selftest.sh
goto end

:failed
echo.
echo   Setup is not finished. Read the MISSING lines above, fix them, then double-click this file again.

:end
echo.
pause
