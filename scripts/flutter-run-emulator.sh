#!/usr/bin/env bash
set -e

source "$(dirname "$0")/_config.sh"

echo "Running Flutter on Android Emulator..."
cd "$FLUTTER_DIR"
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1