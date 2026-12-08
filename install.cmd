@echo off
rem Double-click to install the grandMA3 Claude bridge. See install.ps1.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
pause
