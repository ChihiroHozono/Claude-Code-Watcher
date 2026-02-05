import SwiftUI

/// 一般設定タブView
/// 更新間隔、自動起動、デフォルトターミナル、出力行数を設定
struct GeneralSettingsView: View {

    // MARK: - Properties

    @ObservedObject var settings: UserSettings

    // MARK: - Body

    var body: some View {
        Form {
            // 更新間隔
            Section {
                VStack(alignment: .leading) {
                    HStack {
                        Text("更新間隔")
                        Spacer()
                        Text("\(settings.refreshInterval)秒")
                            .foregroundColor(.secondary)
                    }

                    Slider(
                        value: Binding(
                            get: { Double(settings.refreshInterval) },
                            set: { settings.refreshInterval = Int($0) }
                        ),
                        in: Double(Constants.DefaultValues.minRefreshInterval)...Double(Constants.DefaultValues.maxRefreshInterval),
                        step: 1
                    )
                }
            }

            // 自動起動
            Section {
                Toggle("ログイン時に起動", isOn: $settings.launchAtLogin)
            }

            // デフォルトターミナル
            Section {
                Picker("デフォルトターミナル", selection: Binding(
                    get: { settings.defaultTerminal ?? .terminal },
                    set: { settings.defaultTerminal = $0 }
                )) {
                    Text("自動検出").tag(Optional<TerminalApp>.none)
                    ForEach(TerminalApp.installedApps) { app in
                        Text(app.displayName).tag(Optional(app))
                    }
                }
            }

            // 出力表示行数
            Section {
                VStack(alignment: .leading) {
                    HStack {
                        Text("出力表示行数")
                        Spacer()
                        Text("\(settings.outputLines)行")
                            .foregroundColor(.secondary)
                    }

                    Slider(
                        value: Binding(
                            get: { Double(settings.outputLines) },
                            set: { settings.outputLines = Int($0) }
                        ),
                        in: Double(Constants.DefaultValues.minOutputLines)...Double(Constants.DefaultValues.maxOutputLines),
                        step: 1
                    )
                }
            }

            // 文字サイズ
            Section {
                VStack(alignment: .leading) {
                    HStack {
                        Text("文字サイズ")
                        Spacer()
                        Text("\(Int(settings.fontScale * 100))%")
                            .foregroundColor(.secondary)
                    }

                    HStack(spacing: 12) {
                        // 縮小ボタン
                        Button(action: { settings.decreaseFontScale() }) {
                            Image(systemName: "minus.circle")
                                .font(.system(size: 16))
                        }
                        .buttonStyle(.plain)
                        .disabled(settings.fontScale <= Constants.DefaultValues.minFontScale)

                        // スライダー
                        Slider(
                            value: $settings.fontScale,
                            in: Constants.DefaultValues.minFontScale...Constants.DefaultValues.maxFontScale,
                            step: Constants.DefaultValues.fontScaleStep
                        )

                        // 拡大ボタン
                        Button(action: { settings.increaseFontScale() }) {
                            Image(systemName: "plus.circle")
                                .font(.system(size: 16))
                        }
                        .buttonStyle(.plain)
                        .disabled(settings.fontScale >= Constants.DefaultValues.maxFontScale)

                        // リセットボタン
                        Button(action: { settings.resetFontScale() }) {
                            Text("リセット")
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.bordered)
                        .disabled(settings.fontScale == Constants.DefaultValues.fontScale)
                    }

                    Text("ショートカット: ⌘+ / ⌘- / ⌘0")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Preview

#Preview {
    GeneralSettingsView(settings: UserSettings())
        .frame(width: 400, height: 300)
}
