@echo off
rem Builds the e-PANTAU web app into build\web (upload that folder to Netlify).
rem The Apps Script /exec link comes from api_url.txt; the first run asks for it (see api_url.bat).
cd /d "%~dp0"
call "%~dp0api_url.bat" || (pause & exit /b 1)
flutter build web --release --no-wasm-dry-run --dart-define=EPANTAU_API_URL=%API_URL%
