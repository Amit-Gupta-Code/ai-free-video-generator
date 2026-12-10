@echo off
rem Runs a command in Git Bash, the bash that comes with Git for Windows. Use it from PowerShell or cmd:
rem   scripts\gitbash.cmd scripts/setup.sh
rem   scripts\gitbash.cmd scripts/selftest.sh inside-out
rem   scripts\gitbash.cmd scripts/new_video.sh deep-dive crack-your-knuckles
rem Why: in PowerShell, plain "bash" usually starts WSL (a separate Linux system), which is the wrong one here.
setlocal
set "GB=%ProgramFiles%\Git\bin\bash.exe"
if not exist "%GB%" set "GB=%ProgramW6432%\Git\bin\bash.exe"
if not exist "%GB%" set "GB=%ProgramFiles(x86)%\Git\bin\bash.exe"
if not exist "%GB%" set "GB=%LocalAppData%\Programs\Git\bin\bash.exe"
if not exist "%GB%" for /f "delims=" %%G in ('where git.exe 2^>nul') do if exist "%%~dpG..\bin\bash.exe" set "GB=%%~dpG..\bin\bash.exe"
if not exist "%GB%" goto nogit
"%GB%" %*
exit /b %errorlevel%

:nogit
echo Git Bash was not found. Install Git for Windows (free), open a new terminal, and try again: 1>&2
echo     winget install -e --id Git.Git 1>&2
echo   or download it from https://git-scm.com/download/win 1>&2
exit /b 9009
