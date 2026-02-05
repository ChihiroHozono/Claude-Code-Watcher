import SwiftUI

/// 状態インジケーターView
/// 緑/黄/グレーの丸アイコンを表示、Waiting時は点滅
struct StatusIndicatorView: View {

    // MARK: - Properties

    /// セッションの状態
    let state: SessionState

    /// 点滅アニメーション用の状態
    @State private var isBlinking = false

    // MARK: - Body

    var body: some View {
        Circle()
            .fill(state.color)
            .frame(
                width: Constants.Dimensions.statusIndicatorSize,
                height: Constants.Dimensions.statusIndicatorSize
            )
            .opacity(state.shouldBlink ? (isBlinking ? Constants.Animation.blinkMaxOpacity : Constants.Animation.blinkMinOpacity) : 1.0)
            .animation(
                state.shouldBlink
                    ? Animation.easeInOut(duration: Constants.Animation.blinkDuration).repeatForever(autoreverses: true)
                    : .default,
                value: isBlinking
            )
            .onAppear {
                if state.shouldBlink {
                    isBlinking = true
                }
            }
            .onChange(of: state) { newState in
                isBlinking = newState.shouldBlink
            }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 20) {
        HStack(spacing: 20) {
            StatusIndicatorView(state: .running)
            Text("Running")
        }
        HStack(spacing: 20) {
            StatusIndicatorView(state: .waiting)
            Text("Waiting")
        }
        HStack(spacing: 20) {
            StatusIndicatorView(state: .idle)
            Text("Idle")
        }
        HStack(spacing: 20) {
            StatusIndicatorView(state: .terminated)
            Text("Terminated")
        }
    }
    .padding()
}
