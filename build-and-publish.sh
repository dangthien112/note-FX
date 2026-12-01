#!/bin/bash
# Build and publish NoteFX for all platforms
set -e

REPO="dangthien112/note-FX"
BRANCH="main"
TAG=$(date +%Y%m%d)-v1

echo "=== Building NoteFX ==="

export JAVA_HOME=${JAVA_HOME:-/home/thien/.local/jdk17/jdk-17.0.21.1+2}
export PATH=$JAVA_HOME/bin:$PATH

case "${1}" in
  android)
    echo "Building Android APK..."
    flutter build apk --release
    cp build/app/outputs/flutter-apk/app-release.apk NoteFX.apk
    echo "✅ APK ready: $(ls -lh NoteFX.apk | awk '{print $5}')"
    ;;
  ios)
    echo "Building iOS IPA... (requires macOS)"
    flutter build ios --release
    echo "✅ iOS build done. Open Xcode to archive and export."
    ;;
  windows)
    echo "Creating commit to trigger Windows build on GitHub Actions..."
    git add -A
    git commit -m "chore: trigger windows build $TAG" || echo "No changes to commit"
    git push origin "$BRANCH"
    echo "✅ Pushed! Check: https://github.com/$REPO/actions"
    ;;
  all)
    make android
    make windows
    ;;
  *)
    echo "Usage: $0 [android|ios|windows|all]"
    echo ""
    echo "Platforms:"
    echo "  android  - Build APK (works on Linux)"
    echo "  ios      - Build iOS IPA (requires macOS host)"
    echo "  windows  - Trigger GitHub Actions Windows build"
    echo "  all      - Build Android + trigger Windows"
    exit 1
    ;;
esac
