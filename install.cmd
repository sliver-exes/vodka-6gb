@echo off
rem Double-click: installs the 6 GB build into VODKA v0.6.3 (see install-vodka-6gb.ps1). Close the game and the launcher first.
setlocal
rem Windows PowerShell must not pick up PowerShell 7 module paths (when started from a pwsh window)
set "PSModulePath="
set "PS1=%~dp0install-vodka-6gb.ps1"
if not exist "%PS1%" (
  echo downloading the installer ...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest 'https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/install-vodka-6gb.ps1' -OutFile \"$env:TEMP\install-vodka-6gb.ps1\" -UseBasicParsing"
  set "PS1=%TEMP%\install-vodka-6gb.ps1"
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" %*
echo.
pause
