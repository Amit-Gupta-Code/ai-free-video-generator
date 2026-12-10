@echo off
rem Windows twin of scripts/py, for PowerShell and cmd: runs Python from the skill's private env (~/.faceless-shorts/venv).
rem   scripts\py.cmd scripts\voice.py C:\Users\you\faceless-shorts\my-short
rem   scripts\py.cmd scripts\voice.py --list
setlocal
set "PYTHONUTF8=1"
set "PYTHONIOENCODING=utf-8"
set "HF_HUB_DISABLE_SYMLINKS_WARNING=1"
set "FH=%FACELESS_HOME%"
if "%FH%"=="" set "FH=%USERPROFILE%\.faceless-shorts"
if exist "%FH%\venv\Scripts\python.exe" goto venv
where py >nul 2>nul
if not errorlevel 1 goto launcher
echo Python env not found. Run the setup first:  scripts\gitbash.cmd scripts/setup.sh 1>&2
exit /b 127

:venv
"%FH%\venv\Scripts\python.exe" %*
exit /b %errorlevel%

:launcher
py -3 %*
exit /b %errorlevel%
