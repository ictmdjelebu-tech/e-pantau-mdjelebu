@echo off
rem Used by build_web.bat and build_apk.bat. Sets API_URL to the Apps Script /exec link:
rem read from api_url.txt, or asked for once and saved there. Delete api_url.txt to change it.
set API_URL=
if exist "%~dp0api_url.txt" set /p API_URL=<"%~dp0api_url.txt"
if not defined API_URL (
  echo Tampal pautan /exec Apps Script, contoh: https://script.google.com/macros/s/XXXX/exec
  set /p API_URL=Pautan:
)
echo(%API_URL%| findstr /r /c:"^https://script\.google\.com/macros/s/[A-Za-z0-9_-]*/exec$" >nul
if errorlevel 1 (
  echo Pautan tidak sah: "%API_URL%". Ia mesti bermula dengan https://script.google.com/macros/s/ dan berakhir dengan /exec.
  if exist "%~dp0api_url.txt" echo Betulkan atau padam fail api_url.txt, kemudian cuba lagi.
  exit /b 1
)
>"%~dp0api_url.txt" echo(%API_URL%
echo Menggunakan pautan: %API_URL%
exit /b 0
