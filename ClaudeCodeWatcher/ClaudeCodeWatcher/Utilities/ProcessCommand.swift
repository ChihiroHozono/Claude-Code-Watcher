import Foundation

/// シェルコマンド実行ユーティリティ
/// ps, lsof, sysctlコマンドのラッパー関数を提供
enum ProcessCommand {

    // MARK: - Error Types

    /// コマンド実行エラー
    enum CommandError: Error, LocalizedError {
        case executionFailed(String)
        case parseError(String)
        case processNotFound(Int)

        var errorDescription: String? {
            switch self {
            case .executionFailed(let message):
                return "コマンド実行エラー: \(message)"
            case .parseError(let message):
                return "パースエラー: \(message)"
            case .processNotFound(let pid):
                return "プロセスが見つかりません: PID \(pid)"
            }
        }
    }

    // MARK: - Public Methods

    /// シェルコマンドを実行
    /// - Parameter command: 実行するコマンド
    /// - Returns: コマンドの標準出力
    static func execute(_ command: String) async throws -> String {
        let process = Process()
        let pipe = Pipe()

        process.standardOutput = pipe
        process.standardError = pipe
        process.arguments = ["-c", command]
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.standardInput = nil

        try process.run()
        process.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else {
            throw CommandError.executionFailed("出力をデコードできません")
        }

        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Claude Codeのプロセス一覧を取得
    /// - Returns: ProcessInfoの配列
    static func getClaudeProcesses() async throws -> [ProcessInfo] {
        // psコマンドでプロセス一覧を取得（claude CLIプロセスのみ）
        // grep -v で除外: grep自身、Claude Code Watcher、zshシェル
        let command = "ps aux | grep -E '\\bclaude\\b' | grep -v grep | grep -v 'Claude Code Watcher' | grep -v '/bin/zsh'"
        let output = try await execute(command)

        guard !output.isEmpty else {
            return []
        }

        var processes: [ProcessInfo] = []

        for line in output.components(separatedBy: "\n") {
            if let processInfo = parseProcessLine(line) {
                processes.append(processInfo)
            }
        }

        return processes
    }

    /// プロセスの作業ディレクトリを取得
    /// - Parameter pid: プロセスID
    /// - Returns: 作業ディレクトリのパス
    static func getWorkingDirectory(pid: Int) async throws -> String {
        let command = "lsof -p \(pid) | grep cwd | awk '{print $9}'"
        let output = try await execute(command)

        guard !output.isEmpty else {
            throw CommandError.processNotFound(pid)
        }

        return output
    }

    /// プロセスのCPU使用率を取得
    /// - Parameter pid: プロセスID
    /// - Returns: CPU使用率（%）
    static func getCpuUsage(pid: Int) async throws -> Double {
        let command = "ps -p \(pid) -o %cpu | tail -1"
        let output = try await execute(command)

        guard let usage = Double(output.trimmingCharacters(in: .whitespaces)) else {
            throw CommandError.parseError("CPU使用率をパースできません: \(output)")
        }

        return usage
    }

    /// プロセスのメモリ使用量を取得
    /// - Parameter pid: プロセスID
    /// - Returns: メモリ使用量（MB）
    static func getMemoryUsage(pid: Int) async throws -> Double {
        let command = "ps -p \(pid) -o rss | tail -1"
        let output = try await execute(command)

        guard let rssKB = Double(output.trimmingCharacters(in: .whitespaces)) else {
            throw CommandError.parseError("メモリ使用量をパースできません: \(output)")
        }

        // KBからMBに変換
        return rssKB / 1024.0
    }

    /// 親プロセスのIDを取得
    /// - Parameter pid: プロセスID
    /// - Returns: 親プロセスのID
    static func getParentPid(pid: Int) async throws -> Int {
        let command = "ps -p \(pid) -o ppid | tail -1"
        let output = try await execute(command)

        guard let ppid = Int(output.trimmingCharacters(in: .whitespaces)) else {
            throw CommandError.parseError("親PIDをパースできません: \(output)")
        }

        return ppid
    }

    // MARK: - System Resource Methods

    /// システム全体のCPU使用率を取得
    /// - Returns: CPU使用率（%）
    static func getSystemCpuUsage() async throws -> Double {
        let command = "top -l 1 -n 0 | grep 'CPU usage'"
        let output = try await execute(command)

        // 出力例: "CPU usage: 12.34% user, 5.67% sys, 81.99% idle"
        // user + sys を合計してCPU使用率とする
        let pattern = #"(\d+\.?\d*)\s*%\s*user.*?(\d+\.?\d*)\s*%\s*sys"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(
                  in: output,
                  options: [],
                  range: NSRange(output.startIndex..., in: output)
              ),
              let userRange = Range(match.range(at: 1), in: output),
              let sysRange = Range(match.range(at: 2), in: output),
              let userUsage = Double(output[userRange]),
              let sysUsage = Double(output[sysRange]) else {
            throw CommandError.parseError("CPU使用率をパースできません: \(output)")
        }

        return userUsage + sysUsage
    }

    /// システム全体のメモリ使用率を取得
    /// - Returns: (使用量MB, 総容量MB, 使用率%)
    static func getSystemMemoryUsage() async throws -> (used: Double, total: Double, percentage: Double) {
        // 総メモリ量を取得
        let memSizeCommand = "sysctl -n hw.memsize"
        let memSizeOutput = try await execute(memSizeCommand)

        guard let totalBytes = Double(memSizeOutput.trimmingCharacters(in: .whitespaces)) else {
            throw CommandError.parseError("総メモリ量をパースできません: \(memSizeOutput)")
        }

        let totalMB = totalBytes / 1024.0 / 1024.0

        // vm_statでメモリ統計を取得
        let vmStatCommand = "vm_stat"
        let vmStatOutput = try await execute(vmStatCommand)

        // ページサイズを取得
        let pageSizePattern = #"page size of (\d+) bytes"#
        var pageSize: Double = 16384 // デフォルト値

        if let pageSizeRegex = try? NSRegularExpression(pattern: pageSizePattern, options: []),
           let pageSizeMatch = pageSizeRegex.firstMatch(
               in: vmStatOutput,
               options: [],
               range: NSRange(vmStatOutput.startIndex..., in: vmStatOutput)
           ),
           let pageSizeRange = Range(pageSizeMatch.range(at: 1), in: vmStatOutput),
           let parsedPageSize = Double(vmStatOutput[pageSizeRange]) {
            pageSize = parsedPageSize
        }

        // 各メモリページ数を取得
        func extractPageCount(_ key: String) -> Double {
            let pattern = "\(key):\\s*(\\d+)"
            guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
                  let match = regex.firstMatch(
                      in: vmStatOutput,
                      options: [],
                      range: NSRange(vmStatOutput.startIndex..., in: vmStatOutput)
                  ),
                  let range = Range(match.range(at: 1), in: vmStatOutput),
                  let count = Double(vmStatOutput[range]) else {
                return 0
            }
            return count
        }

        let pagesActive = extractPageCount("Pages active")
        let pagesWired = extractPageCount("Pages wired down")
        let pagesCompressed = extractPageCount("Pages occupied by compressor")
        let pagesSpeculative = extractPageCount("Pages speculative")

        // 使用中メモリ = active + wired + compressed + speculative
        let usedPages = pagesActive + pagesWired + pagesCompressed + pagesSpeculative
        let usedMB = (usedPages * pageSize) / 1024.0 / 1024.0

        let percentage = (usedMB / totalMB) * 100.0

        return (used: usedMB, total: totalMB, percentage: percentage)
    }

    /// プロセスの起動時刻を取得
    /// - Parameter pid: プロセスID
    /// - Returns: 起動時刻
    static func getLaunchTime(pid: Int) async throws -> Date {
        let command = "ps -p \(pid) -o lstart | tail -1"
        let output = try await execute(command)

        let formatter = DateFormatter()
        formatter.dateFormat = "EEE MMM d HH:mm:ss yyyy"
        formatter.locale = Locale(identifier: "en_US_POSIX")

        guard let date = formatter.date(from: output.trimmingCharacters(in: .whitespaces)) else {
            // パースに失敗した場合は現在時刻を返す
            return Date()
        }

        return date
    }

    /// 指定されたプロセスがこのアプリ（Claude Code Watcher）の子プロセスかどうかを判定
    /// 埋め込みターミナルで起動されたClaude Codeを検出するために使用
    /// - Parameter pid: チェックするプロセスID
    /// - Returns: このアプリの子プロセスの場合はtrue
    static func isChildOfCurrentApp(pid: Int) async -> Bool {
        let currentAppPid = Foundation.ProcessInfo.processInfo.processIdentifier
        var checkPid = pid
        var depth = 0
        let maxDepth = 10 // 無限ループ防止

        while checkPid > 1 && depth < maxDepth {
            do {
                let parentPid = try await getParentPid(pid: checkPid)

                // 親プロセスがこのアプリの場合
                if parentPid == Int(currentAppPid) {
                    return true
                }

                // 親プロセスを辿る
                checkPid = parentPid
                depth += 1
            } catch {
                // プロセスが見つからない等のエラーの場合は終了
                break
            }
        }

        return false
    }

    // MARK: - Private Methods

    /// psコマンドの出力行をパース
    /// - Parameter line: psコマンドの出力行
    /// - Returns: ProcessInfo（パース失敗時はnil）
    private static func parseProcessLine(_ line: String) -> ProcessInfo? {
        let components = line.split(separator: " ", omittingEmptySubsequences: true)

        guard components.count >= 11,
              let pid = Int(components[1]),
              let cpuUsage = Double(components[2]),
              let memoryUsage = Double(components[3]) else {
            return nil
        }

        let processName = String(components[10...].joined(separator: " "))

        // Claude関連のプロセスのみを対象とする
        guard processName.lowercased().contains(Constants.ProcessDetection.claudeProcessPattern) else {
            return nil
        }

        return ProcessInfo(
            pid: pid,
            processName: processName,
            parentPid: 0, // 後で取得
            launchTime: Date(), // 後で取得
            cpuUsage: cpuUsage,
            memoryUsage: memoryUsage / 1024.0 // KBからMBに変換
        )
    }
}
