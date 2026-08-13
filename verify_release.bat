@echo off
setlocal

node tooling\source_sanity_check.mjs || exit /b 1
call flutter pub get || exit /b 1
call flutter analyze || exit /b 1
call flutter test || exit /b 1

pushd functions
call npm ci || exit /b 1
call npm run check || exit /b 1
call npm audit --omit=dev --audit-level=high || exit /b 1
popd

echo FOMO Club 6.1.1 source checks passed. Continue with FINAL_RELEASE_GUIDE_AR.md.
