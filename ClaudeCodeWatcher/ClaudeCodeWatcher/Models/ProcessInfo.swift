import Foundation

/// プロセス情報を表す構造体
/// PID、プロセス名、親PID、起動時刻、CPU/メモリ使用率を保持
struct ProcessInfo: Identifiable, Equatable, Codable {

    // MARK: - Properties

    /// プロセスID
    let pid: Int

    /// プロセス名
    let processName: String

    /// 親プロセスID
    let parentPid: Int

    /// 起動時刻
    let launchTime: Date

    /// CPU使用率（0〜100%）
    var cpuUsage: Double

    /// メモリ使用量（MB）
    var memoryUsage: Double

    // MARK: - Identifiable

    /// 識別子としてPIDを使用
    var id: Int { pid }

    // MARK: - Initialization

    /// イニシャライザ
    /// - Parameters:
    ///   - pid: プロセスID
    ///   - processName: プロセス名
    ///   - parentPid: 親プロセスID
    ///   - launchTime: 起動時刻
    ///   - cpuUsage: CPU使用率（0〜100%）
    ///   - memoryUsage: メモリ使用量（MB）
    init(
        pid: Int,
        processName: String,
        parentPid: Int,
        launchTime: Date = Date(),
        cpuUsage: Double = 0.0,
        memoryUsage: Double = 0.0
    ) {
        self.pid = pid
        self.processName = processName
        self.parentPid = parentPid
        self.launchTime = launchTime
        // CPU使用率を0〜100%の範囲に制限
        self.cpuUsage = min(max(cpuUsage, 0.0), 100.0)
        // メモリ使用量は0以上に制限
        self.memoryUsage = max(memoryUsage, 0.0)
    }

    // MARK: - Equatable

    /// 等価性の比較（PIDで判定）
    static func == (lhs: ProcessInfo, rhs: ProcessInfo) -> Bool {
        lhs.pid == rhs.pid
    }
}
