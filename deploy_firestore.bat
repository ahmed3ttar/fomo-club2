@echo off
setlocal

where firebase >nul 2>nul
if errorlevel 1 (
  echo Firebase CLI is not installed.
  echo Run: npm install -g firebase-tools
  exit /b 1
)

firebase use fomo-pantry
if errorlevel 1 exit /b 1

firebase deploy --only firestore:rules,firestore:indexes
if errorlevel 1 exit /b 1

echo Firestore rules and indexes are live.
endlocal
