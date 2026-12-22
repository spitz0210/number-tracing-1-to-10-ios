#!/usr/bin/env bash
set -euo pipefail

echo "=== 數字小探險 1–10 iOS/iPadOS App — Mac Mini 快速建置與啟動腳本 ==="

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "❌ 找不到 xcodebuild，請先從 App Store 安裝 Xcode 並執行 sudo xcode-select -s /Applications/Xcode.app"
  exit 1
fi

echo "✓ 偵測到 Xcode：$(xcodebuild -version | tr '\n' ' ')"

# 若本機已安裝 xcodegen 且使用者想重新產生專案，可傳入 --regen
if [[ "${1:-}" == "--regen" ]]; then
  if command -v xcodegen >/dev/null 2>&1; then
    echo "→ 使用 xcodegen 重新產生 NumberTracing.xcodeproj..."
    xcodegen generate
  else
    echo "ℹ️ 未安裝 xcodegen（可用 brew install xcodegen 安裝），將直接使用現有 NumberTracing.xcodeproj"
  fi
fi

# 找一台可用的 iPad 模擬器來編譯並執行單元測試
SIMULATOR_ID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
data = json.load(sys.stdin)
candidates = []
for runtime, devices in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for d in devices:
        if d.get("isAvailable"):
            candidates.append((0 if "iPad" in d.get("name", "") else 1, d["name"], d["udid"]))
candidates.sort()
print(candidates[0][2] if candidates else "")
')

if [[ -n "$SIMULATOR_ID" ]]; then
  echo "→ 使用模擬器 ($SIMULATOR_ID) 執行編譯與單元測試..."
  xcodebuild \
    -project NumberTracing.xcodeproj \
    -scheme NumberTracing \
    -destination "id=$SIMULATOR_ID" \
    CODE_SIGNING_ALLOWED=NO \
    test
  echo "✅ 編譯與單元測試全數通過！"
else
  echo "⚠️ 找不到可用的 iOS 模擬器，先執行模擬器建置檢查..."
  xcodebuild \
    -project NumberTracing.xcodeproj \
    -scheme NumberTracing \
    -sdk iphonesimulator \
    CODE_SIGNING_ALLOWED=NO \
    build
fi

echo "→ 開啟 Xcode 專案..."
open NumberTracing.xcodeproj
