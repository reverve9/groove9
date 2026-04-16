#!/bin/bash
set -e

# ──────────────────────────────────────────────
# Groove9 macOS 빌드 + 아카이브 + 노터리제이션 + DMG
# Xcode의 Archive → Distribute (Developer ID) 와 동일한 흐름
# 사용법: ./scripts/notarize.sh
# ──────────────────────────────────────────────

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ARCHIVE_PATH="$PROJECT_DIR/build/Groove9.xcarchive"
EXPORT_PATH="$PROJECT_DIR/build/export"
EXPORT_PLIST="$PROJECT_DIR/macos/ExportOptions.plist"
DMG_PATH="$PROJECT_DIR/Groove9.dmg"

# ── 1. Flutter 빌드 ──
echo ""
echo "🔨 Flutter macOS 릴리즈 빌드..."
cd "$PROJECT_DIR"
flutter build macos --release

# ── 2. Xcode 아카이브 ──
echo ""
echo "📦 Xcode 아카이브..."
xcodebuild archive \
    -workspace macos/Runner.xcworkspace \
    -scheme Runner \
    -configuration Release \
    -archivePath "$ARCHIVE_PATH" \
    | tail -3

echo "✅ 아카이브 완료"

# ── 3. Export + 노터리제이션 (Xcode가 자동 처리) ──
echo ""
echo "📤 Export + 노터리제이션 중... (몇 분 소요)"
rm -rf "$EXPORT_PATH"
xcodebuild -exportArchive \
    -archivePath "$ARCHIVE_PATH" \
    -exportPath "$EXPORT_PATH" \
    -exportOptionsPlist "$EXPORT_PLIST" \
    | tail -5

echo "✅ Export + 노터리제이션 완료"

# ── 4. DMG 생성 ──
APP_FILE=$(find "$EXPORT_PATH" -name "*.app" -maxdepth 1 | head -1)
if [ -z "$APP_FILE" ]; then
    echo "❌ Export된 .app 파일을 찾을 수 없습니다."
    exit 1
fi

echo ""
echo "💿 DMG 생성..."
rm -f "$DMG_PATH"
hdiutil create -volname "Groove9" \
    -srcfolder "$APP_FILE" \
    -ov -format UDZO \
    "$DMG_PATH"

# ── 완료 ──
echo ""
echo "============================================"
echo "✅ 완료!"
echo "   DMG: $DMG_PATH"
echo "   APP: $APP_FILE"
echo "============================================"
