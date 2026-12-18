@echo off
setlocal
set "SCRIPT=%~dp0logbook2pdf.sh"
set "BASH=C:\Program Files\Git\bin\bash.exe"
if not exist "%BASH%" set "BASH=C:\Program Files (x86)\Git\bin\bash.exe"
if not exist "%BASH%" (
  echo ERROR: Git Bash ^(bash.exe^) not found.
  echo Install Git for Windows from https://git-scm.com/download/win
  pause
  exit /b 1
)
if "%~1"=="" (
  echo Drag a .txt file onto this .bat file.
  echo Or run:  %~nx0 ^<file.txt^>
  pause
  exit /b 1
)
"%BASH%" "%SCRIPT%" "%~1"
echo.
pause
