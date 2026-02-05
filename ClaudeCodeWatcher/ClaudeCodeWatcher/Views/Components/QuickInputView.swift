import SwiftUI

/// クイック入力View
/// 入力待ち状態のセッションに対してYes/Noボタンやカスタム入力を提供
struct QuickInputView: View {

    // MARK: - Properties

    /// 対象セッション
    @ObservedObject var session: Session

    /// カスタム入力テキスト
    @State private var customText: String = ""

    /// テキストフィールドにフォーカスがあるか
    @FocusState private var isTextFieldFocused: Bool

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // プリセットボタン行
            HStack(spacing: 8) {
                // Yesボタン
                Button {
                    sendText("Yes")
                } label: {
                    Text("Yes")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.green)
                        .cornerRadius(4)
                }
                .buttonStyle(BorderlessButtonStyle())

                // Noボタン
                Button {
                    sendText("No")
                } label: {
                    Text("No")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.8))
                        .cornerRadius(4)
                }
                .buttonStyle(BorderlessButtonStyle())

                Spacer()
            }

            // カスタム入力行
            HStack(spacing: 6) {
                TextField("入力...", text: $customText)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 11))
                    .frame(minWidth: 80)
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        if !customText.isEmpty {
                            sendText(customText)
                        }
                    }

                // 送信ボタン
                Button {
                    sendText(customText)
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.white)
                        .padding(6)
                        .background(customText.isEmpty ? Color.gray : Color.blue)
                        .cornerRadius(4)
                }
                .buttonStyle(BorderlessButtonStyle())
                .disabled(customText.isEmpty)
            }
        }
        .padding(8)
        .background(Color.yellow.opacity(0.1))
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.yellow.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Private Methods

    /// テキストを送信
    /// - Parameter text: 送信するテキスト
    private func sendText(_ text: String) {
        TerminalIntegrationService.shared.sendText(text, to: session)
        customText = ""
        isTextFieldFocused = false
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 16) {
        QuickInputView(
            session: Session(
                processInfo: ProcessInfo(
                    pid: 12345,
                    processName: "claude",
                    parentPid: 1234,
                    cpuUsage: 0.0,
                    memoryUsage: 100.0
                ),
                workingDirectory: "/Users/user/Projects/my-project",
                state: .waiting
            )
        )
    }
    .frame(width: 300)
    .padding()
}
