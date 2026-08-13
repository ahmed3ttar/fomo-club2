#!/usr/bin/env bash
set -euo pipefail

node tooling/source_sanity_check.mjs
flutter pub get
flutter analyze
flutter test

(
  cd functions
  npm ci
  npm run check
  npm audit --omit=dev --audit-level=high
)

echo "FOMO Club 6.1.1 source checks passed. Continue with FINAL_RELEASE_GUIDE_AR.md."
