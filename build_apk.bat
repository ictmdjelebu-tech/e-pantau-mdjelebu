@echo off
rem Builds the Android APK: build\app\outputs\flutter-apk\app-release.apk
rem The Apps Script /exec link comes from api_url.txt; the first run asks for it (see api_url.bat).
rem Users' phones need the owner's release key in android\key.properties (docs/MODUL_PEMASANGAN.md).
cd /d "%~dp0"
call "%~dp0api_url.bat" || (pause & exit /b 1)
if not exist "%~dp0android\key.properties" echo AMARAN: android\key.properties tiada - APK ditandatangani dengan kunci debug (untuk ujian sahaja).
flutter build apk --release --dart-define=EPANTAU_API_URL=%API_URL%
