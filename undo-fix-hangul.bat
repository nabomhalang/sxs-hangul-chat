@echo off
rem Undo what fix-hangul.bat changed.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0fix-hangul.ps1" -Undo
pause
