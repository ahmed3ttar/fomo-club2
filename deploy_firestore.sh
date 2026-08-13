#!/usr/bin/env bash
set -euo pipefail

if ! command -v firebase >/dev/null 2>&1; then
  echo "Firebase CLI is not installed. Run: npm install -g firebase-tools" >&2
  exit 1
fi

firebase use fomo-pantry
firebase deploy --only firestore:rules,firestore:indexes
echo "Firestore rules and indexes are live."
