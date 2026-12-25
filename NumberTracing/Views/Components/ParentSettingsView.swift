import SwiftUI

/// 家長控制與感官無障礙設定畫面
struct ParentSettingsView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var showResetAlert = false

    var body: some View {
        @Bindable var bindableStore = store

        NavigationStack {
            Form {
                Section {
                    Toggle("開啟柔和音效", isOn: $bindableStore.settings.soundEffectsEnabled)
                    Toggle("開啟生動語音引導與稱讚", isOn: $bindableStore.settings.voiceEnabled)

                    if store.settings.voiceEnabled {
                        Picker("語音角色", selection: $bindableStore.settings.voiceStyle) {
                            ForEach(VoiceStyle.allCases) { style in
                                Label(style.displayName, systemImage: style.symbolName).tag(style)
                            }
                        }
                        .onChange(of: store.settings.voiceStyle) { _, _ in
                            AudioManager.shared.playVoiceSequence([.preview, .enPreview], settings: store.settings)
                        }

                        Text(store.settings.voiceStyle.shortDescription)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("音量大小")
                            Spacer()
                            Text("\(Int(store.settings.soundVolume * 100))%")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $bindableStore.settings.soundVolume, in: 0.1...1.0, step: 0.05)
                            .tint(Color(hex: "#4A90D9"))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("語音速度（越低越慢越清晰）")
                            Spacer()
                            Text(speechRateDescription(store.settings.speechRate))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $bindableStore.settings.speechRate, in: 0.30...0.52, step: 0.02)
                            .tint(Color(hex: "#4A90D9"))
                    }

                    Button {
                        AudioManager.shared.playSoftTap(settings: store.settings)
                        AudioManager.shared.playVoiceSequence([.preview, .enPreview], settings: store.settings)
                    } label: {
                        Label("試聽台灣國語引導與英文稱讚", systemImage: "speaker.wave.2.fill")
                    }
                } header: {
                    Text("聲音與感官調整")
                } footer: {
                    Text("內建兩套自然生動的雙語人聲包（活潑小臻姊姊＋童趣英文、溫柔小雨老師＋親切英文），離線即可流暢播放且無突發刺耳聲響。")
                }

                Section("描寫引導與視覺回饋") {
                    Picker("描寫判定容錯", selection: $bindableStore.settings.forgivenessLevel) {
                        ForEach(ForgivenessLevel.allCases) { level in
                            Text(level.displayName).tag(level)
                        }
                    }

                    Picker("描寫軌跡特效", selection: $bindableStore.settings.trailStyle) {
                        ForEach(TrailStyle.allCases) { style in
                            Label(style.displayName, systemImage: style.symbolName).tag(style)
                        }
                    }

                    Toggle("舒緩低刺激模式（減少動畫粒子）", isOn: $bindableStore.settings.calmSensoryMode)
                }

                Section {
                    Toggle("練習畫面啟用長按返回鎖", isOn: $bindableStore.settings.requireParentalLockToExitTracing)
                } header: {
                    Text("防誤觸保護")
                } footer: {
                    Text("開啟後，需長按返回鍵 2 秒才能離開描寫練習，避免孩子專注時誤觸跳出。")
                }

                Section("學習進度與測試工具") {
                    HStack {
                        Text("已解鎖貼紙")
                        Spacer()
                        Text("\(store.unlockedStickerCount) / 10 張")
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        store.unlockAllStickersForPreview()
                        AudioManager.shared.playCelebrationChime(settings: store.settings)
                    } label: {
                        Label("解鎖全部貼紙（家長預覽用）", systemImage: "star.circle.fill")
                    }

                    Button(role: .destructive) {
                        showResetAlert = true
                    } label: {
                        Label("重置所有學習進度", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .navigationTitle("家長專區")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .alert("確定要重置所有進度嗎？", isPresented: $showResetAlert) {
                Button("取消", role: .cancel) {}
                Button("重置", role: .destructive) {
                    store.resetProgress()
                }
            } message: {
                Text("這會清除目前已收集的貼紙與完成紀錄，但會保留您的聲音與無障礙設定。")
            }
        }
    }

    private func speechRateDescription(_ rate: Float) -> String {
        switch rate {
        case ..<0.38: return "非常緩慢"
        case 0.38..<0.45: return "清晰柔和（推薦）"
        default: return "標準語速"
        }
    }
}
