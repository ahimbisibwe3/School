#!/usr/bin/env bash
# Builds one release APK, for arm64-v8a only (most current phones).
# Usage: STORAGE_URL=https://... bash tool/build_apk_arm64.sh
set -euo pipefail
flutter build apk --release --split-per-abi --target-platform android-arm64 \
  --dart-define="STORAGE_URL=${STORAGE_URL:-}" -v
ls -la build/app/outputs/flutter-apk/*-release.apk
