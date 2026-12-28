@echo off
rem Deploys apps_script\ to Google Apps Script from this PC, after the backend tests pass.
rem The existing web app deployment is updated, so the /exec URL stays the same.
rem
rem One-time setup (see SETUP.md, "Deploying the backend with clasp"):
rem   npm install -g @google/clasp@2.4.2
rem   clasp login
rem   copy .clasp.json.example .clasp.json   then put your Script ID in it
rem   setx EPANTAU_DEPLOYMENT_ID "AKfy..."  (Deploy > Manage deployments > Deployment ID), open a new terminal
cd /d "%~dp0"

if not exist .clasp.json (
  echo .clasp.json tiada. Salin .clasp.json.example kepada .clasp.json dan isikan Script ID.
  exit /b 1
)
if "%EPANTAU_DEPLOYMENT_ID%"=="" (
  echo EPANTAU_DEPLOYMENT_ID belum ditetapkan. Lihat arahan di atas fail ini.
  exit /b 1
)

echo [1/3] Ujian backend...
node apps_script_tests\run.js || goto :fail
node apps_script_tests\security_ops.js || goto :fail

echo [2/3] Muat naik kod ke Apps Script...
call clasp push --force || goto :fail

echo [3/3] Kemas kini deployment (URL kekal sama)...
call clasp deploy --deploymentId %EPANTAU_DEPLOYMENT_ID% --description "Kemas kini %DATE% %TIME:~0,5%" || goto :fail

echo Selesai. Uji pautan /exec dalam tetingkap inkognito.
exit /b 0

:fail
echo GAGAL. Langkah seterusnya tidak dijalankan; versi yang sedang digunakan tidak berubah.
exit /b 1
