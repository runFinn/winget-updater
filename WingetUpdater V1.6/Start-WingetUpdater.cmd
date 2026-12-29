@echo off
title WinGet Update-Center
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0WingetUpdater.ps1" %*
if errorlevel 1 pause
