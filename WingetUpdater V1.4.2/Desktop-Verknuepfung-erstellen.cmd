@echo off
rem Erstellt auf dem Desktop des aktuellen Benutzers die Verknuepfung "WinGet Update-Center",
rem die auf Start-WingetUpdater.cmd in DIESEM Ordner zeigt.
rem Wird der Ordner spaeter verschoben, diese Datei einfach erneut ausfuehren.
title WinGet Update-Center - Desktop-Verknuepfung
set "TOOLDIR=%~dp0"
if not exist "%TOOLDIR%Start-WingetUpdater.cmd" (
  echo Start-WingetUpdater.cmd wurde in diesem Ordner nicht gefunden.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ^
  "$dir = $env:TOOLDIR.TrimEnd('\');" ^
  "$desk = [Environment]::GetFolderPath('Desktop');" ^
  "$lnk = Join-Path $desk 'WinGet Update-Center.lnk';" ^
  "$s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk);" ^
  "$s.TargetPath = Join-Path $dir 'Start-WingetUpdater.cmd';" ^
  "$s.Arguments = '';" ^
  "$s.WorkingDirectory = $dir;" ^
  "$s.IconLocation = $env:SystemRoot + '\System32\shell32.dll,238';" ^
  "$s.WindowStyle = 7;" ^
  "$s.Description = 'Installierte Programme mit winget auf Updates pruefen';" ^
  "$s.Save();" ^
  "Write-Host ('Verknuepfung erstellt: ' + $lnk) -ForegroundColor Green;" ^
  "Start-Sleep -Seconds 3"
if errorlevel 1 (
  echo Die Verknuepfung konnte nicht erstellt werden.
  pause
  exit /b 1
)
