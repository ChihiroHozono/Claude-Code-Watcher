import Foundation

/// 状態判定サービス
/// CPU使用率やI/O状態からセッションの状態を判定
enum StateDetectorService {

    // MARK: - Constants

    /// CPU使用率の閾値
    private enum Threshold {
        /// Running判定の閾値（これ以上でRunning）
        static let runningCPU: Double = 5.0

        /// Idle判定の閾値（これ以下でIdle/Waiting）
        static let idleCPU: Double = 1.0
    }

    // MARK: - Public Methods

    /// CPU使用率とI/O状態からセッション状態を判定
    /// - Parameters:
    ///   - cpuUsage: CPU使用率（%）
    ///   - ioWaiting: I/O待機状態かどうか
    /// - Returns: 判定されたセッション状態
    static func detectState(cpuUsage: Double, ioWaiting: Bool) -> SessionState {
        // CPU使用率が高い場合はRunning
        if cpuUsage > Threshold.runningCPU {
            return .running
        }

        // CPU使用率が低い場合
        if cpuUsage <= Threshold.idleCPU {
            // I/O待機中ならWaiting（ユーザー入力待ち）
            if ioWaiting {
                return .waiting
            }
            // そうでなければIdle
            return .idle
        }

        // 中間の場合はRunning
        return .running
    }

    /// プロセス情報から状態を判定
    /// - Parameter processInfo: プロセス情報
    /// - Returns: 判定されたセッション状態
    static func detectState(from processInfo: ProcessInfo) -> SessionState {
        // TODO: I/O状態の検出を実装
        return detectState(cpuUsage: processInfo.cpuUsage, ioWaiting: false)
    }

    /// 複数の指標から総合的に状態を判定
    /// - Parameters:
    ///   - cpuUsage: CPU使用率（%）
    ///   - memoryUsage: メモリ使用量（MB）
    ///   - ioWaiting: I/O待機状態
    ///   - lastOutputTime: 最後の出力時刻
    /// - Returns: 判定されたセッション状態
    static func detectState(
        cpuUsage: Double,
        memoryUsage: Double,
        ioWaiting: Bool,
        lastOutputTime: Date?
    ) -> SessionState {
        // 基本的な状態判定
        let baseState = detectState(cpuUsage: cpuUsage, ioWaiting: ioWaiting)

        // 最後の出力から一定時間経過している場合の追加判定
        if let lastOutput = lastOutputTime {
            let timeSinceOutput = Date().timeIntervalSince(lastOutput)

            // 30秒以上出力がなく、CPU使用率が低い場合はWaiting
            if timeSinceOutput > 30 && cpuUsage <= Threshold.idleCPU {
                return .waiting
            }
        }

        return baseState
    }

    /// プロセスが入力待ち状態かどうかを判定
    /// - Parameter processInfo: プロセス情報
    /// - Returns: 入力待ちかどうか
    static func isWaitingForInput(_ processInfo: ProcessInfo) -> Bool {
        // CPU使用率が非常に低い場合は入力待ちの可能性が高い
        return processInfo.cpuUsage < Threshold.idleCPU
    }

    /// プロセスがアクティブに動作中かどうかを判定
    /// - Parameter processInfo: プロセス情報
    /// - Returns: アクティブかどうか
    static func isActive(_ processInfo: ProcessInfo) -> Bool {
        return processInfo.cpuUsage > Threshold.runningCPU
    }
}
