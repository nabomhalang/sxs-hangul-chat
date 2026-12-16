@echo off
rem Fix Korean (Hangul) typing in emulator game chat. Asks before each change.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0fix-hangul.ps1"
pause
