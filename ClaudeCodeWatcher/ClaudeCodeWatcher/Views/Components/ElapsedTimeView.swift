import SwiftUI
import Combine

/// 経過時間を表示するView
/// HH:MM:SS形式でリアルタイム更新
struct ElapsedTimeView: View {

    // MARK: - Properties

    /// 開始時刻
    let startTime: Date

    /// 現在の経過時間（秒）
    @State private var elapsedSeconds: TimeInterval = 0

    /// タイマーのキャンセラブル
    @State private var timerCancellable: AnyCancellable?

    // MARK: - Body

    var body: some View {
        Text(TimeFormatter.formatElapsedTime(elapsedSeconds))
            .font(.system(.caption, design: .monospaced))
            .foregroundColor(.secondary)
            .onAppear {
                startTimer()
            }
            .onDisappear {
                stopTimer()
            }
    }

    // MARK: - Private Methods

    /// タイマーを開始
    private func startTimer() {
        // 初期値を設定
        elapsedSeconds = Date().timeIntervalSince(startTime)

        // 1秒ごとに更新
        timerCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { _ in
                elapsedSeconds = Date().timeIntervalSince(startTime)
            }
    }

    /// タイマーを停止
    private func stopTimer() {
        timerCancellable?.cancel()
        timerCancellable = nil
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 20) {
        ElapsedTimeView(startTime: Date().addingTimeInterval(-3661)) // 1時間1分1秒前
        ElapsedTimeView(startTime: Date().addingTimeInterval(-61)) // 1分1秒前
        ElapsedTimeView(startTime: Date().addingTimeInterval(-5)) // 5秒前
    }
    .padding()
}
