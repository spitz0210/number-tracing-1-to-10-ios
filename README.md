# 數字小探險 1–10（iOS / iPadOS 描寫 App）

專為 **5 歲輕微自閉症男童** 設計的數字 1 到 10 手寫／描寫與數量認知 iOS / iPadOS App（Swift / SwiftUI + UIKit `UIBezierPath` + `AVFoundation`）。

完整原始規格請見 [`SPEC.md`](./SPEC.md)，Mac Mini 接手編譯與模擬器執行說明請見 [`MAC_MINI_HANDOFF.md`](./MAC_MINI_HANDOFF.md)。

## 功能特色

- **極簡低干擾設計**：柔和粉藍暖黃漸層背景、高對比大圓角介面、無廣告、無外部連結、無突發刺耳音效。
- **1 至 10 完整筆順引導與動態磁吸**：
  - 使用 UIKit `UIBezierPath` 與 `coalescedTouches` 同時支援 **Apple Pencil** 與手指觸控。
  - 內建動態流動虛線、方向箭頭、閃爍脈動光點（Pulse Dot）與多筆畫序號提示。
  - **高容錯動態吸附機制**：當筆跡靠近正確軌道時柔和吸附前進，接近終點自動完成，建立滿滿成就感。
  - **即時視覺粒子特效**：可切換「彩虹流星」、「閃亮星星」與「溫柔泡泡」。
- **具象數量對應互動**：1 隻小熊、2 顆蘋果、3 隻小兔子……至 10 艘太空船，點擊或按「一起數數」會伴隨五聲音階與緩慢清晰的繁體中文數數聲。
- **0.5 秒內即時正向回饋與獎勵**：
  - 完成描寫後立即綻放溫和煙火、漂浮泡泡與可愛角色歡呼音效。
  - **貼紙收集冊（Sticker Book）**：每完成一個數字解鎖專屬貼紙；集滿 10 張解鎖 **「餵小動物吃餅乾」互動小遊戲**。
  - **無挫折引導**：永不出現紅叉或懲罰音效，停滯或偏離時溫柔閃爍光環並以語音鼓勵「我們再試一次看看喔！」。
- **無障礙與家長控制**：
  - **家長長按鎖**（需長按 2 秒才可開啟家長專區或離開練習畫面，防止誤觸）。
  - 可調整音量、語音速度、磁吸容錯等級、筆跡特效與舒緩低刺激模式。

## Mac Mini 快速開始

```bash
git clone https://github.com/spitz0210/number-tracing-1-to-10-ios.git
cd number-tracing-1-to-10-ios
chmod +x setup_mac.sh
./setup_mac.sh
```

或直接以 Xcode 開啟 `NumberTracing.xcodeproj`，選擇 **iPad 模擬器**（例如 iPad Pro / iPad Air 橫向）按 `⌘ + R` 即可執行。
