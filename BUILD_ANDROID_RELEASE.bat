@echo off
setlocal
cd /d "%~dp0"

echo.
echo ==========================================
echo     FOMO Club - Standard Flutter Build
echo ==========================================
echo.

where flutter >nul 2>nul
if errorlevel 1 (
  echo ERROR: Flutter is not available in PATH.
  echo Run flutter doctor first, then open this folder again.
  goto :failed
)

call flutter pub get
if errorlevel 1 goto :failed

call flutter build apk --release
if errorlevel 1 goto :failed

echo.
echo DONE:
echo build\app\outputs\flutter-apk\app-release.apk
echo.
pause
exit /b 0

:failed
echo.
echo Build stopped. The first real error is shown above.
echo.
pause
exit /b 1
