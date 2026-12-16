@echo off
rem Press Enter in the emulator game chat to send. Keep this window open (minimized is fine).
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0enter-send.ps1"
