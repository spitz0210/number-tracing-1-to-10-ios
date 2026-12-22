# Mac Mini 接手開發與測試指南

這份專案已依據 [`SPEC.md`](./SPEC.md) 完成完整 SwiftUI / UIKit 程式碼、1–10 筆順資料、磁吸描寫引擎、低延遲合成音效、繁體中文語音、貼紙收集冊、餵餅乾互動小遊戲、家長長按鎖、單元測試與現成的 `NumberTracing.xcodeproj`。

## 步驟一：在 Mac Mini 下載專案

```bash
git clone https://github.com/spitz0210/number-tracing-1-to-10-ios.git
cd number-tracing-1-to-10-ios
```

## 步驟二：一鍵編譯、跑測試並開啟 Xcode

```bash
chmod +x setup_mac.sh
./setup_mac.sh
```

> 若想在 Xcode 中直接安裝到實體 iPad 測試（含 Apple Pencil）：
> 1. 在 Xcode 左側點選 `NumberTracing` 專案 → Target `NumberTracing` → **Signing & Capabilities**。
> 2. 勾選 **Automatically manage signing** 並選擇你的 Apple ID / Team。
> 3. 接上 iPad 後按 `⌘ + R` 執行。

## 步驟三：交給 Mac Mini 上的 Antigravity 繼續微調（可選）

如果你在家裡的 Mac Mini 上使用 Antigravity，可以直接在這個資料夾開啟對話，並貼上以下提示詞讓本機 Agent 幫你跑模擬器與進階優化：

```text
請閱讀這個專案的 SPEC.md 與所有 Swift 原始碼，在我的 Mac Mini 上用 xcodebuild 驗證 iPad 模擬器建置與 TracingEngineTests 單元測試。若有任何編譯警告或可優化的筆順手感，請修正並在 iPad 模擬器啟動 App 讓我驗收。
```

## 驗收檢查清單（對應 SPEC.md）

1. **無廣告與外部連結**：全介面無任何廣告或外連。
2. **1 到 10 完整筆順與磁吸修正**：在 iPad 模擬器或實機依序測試數字 `1`–`10`（特別檢查多筆畫的 `4`、`5`、`10`）。
3. **0.5 秒內正向回饋**：描寫完成瞬間應立刻綻放溫和煙火、播放和弦並唸出鼓勵語音。
4. **貼紙冊與小遊戲**：長按首頁右上角「家長專區」2 秒，可一鍵點選「解鎖全部貼紙與小遊戲（家長預覽用）」快速驗證 10 張貼紙與「餵小動物吃餅乾」互動遊戲。
