@echo off
rem Runs dev.ps1 without needing script execution turned on in Windows.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dev.ps1"
