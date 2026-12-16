@echo off
rem Builds and installs the CWStudio FMX Components Library (see Install.ps1). Pass -Uninstall to remove it.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" %*
set RC=%ERRORLEVEL%
pause
exit /b %RC%
