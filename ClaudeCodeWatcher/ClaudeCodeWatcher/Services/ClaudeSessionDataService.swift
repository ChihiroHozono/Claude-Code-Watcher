import Foundation
import SwiftUI

/// Claude Codeのセッションデータを管理するサービス
/// ~/.claude/projects/ 配下のJSONLファイルから出力を読み取り、キャッシュする
@MainActor
final class ClaudeSessionDataService: ObservableObject {

    // MARK: - Types

    /// セッションインデックスのJSON構造
    private struct SessionIndex: Codable {
        let entries: [SessionEntry]
    }

    /// セッションエントリのJSON構造
    private struct SessionEntry: Codable {
        let sessionId: String
        let fullPath: String?
        let modified: String?
        let projectPath: String?
        let fileMtime: Int64?  // ミリ秒Unix timestamp
        let created: String?   // ISO 8601形式の作成時刻
        let summary: String?       // セッションの要約
        let firstPrompt: String?   // 最初のプロンプト
        let messageCount: Int?     // メッセージ数
    }

    /// JSONLの各行のJSON構造（assistant出力を取得するため）
    private struct JSONLMessage: Codable {
        let type: String?
        let message: MessageContent?
    }

    /// メッセージコンテンツ
    private struct MessageContent: Codable {
        let role: String?
        let content: [ContentBlock]?
    }

    /// コンテンツブロック
    private struct ContentBlock: Codable {
        let type: String?
        let text: String?
    }

    // MARK: - Published Properties

    /// PIDをキーとした出力キャッシュ（同じディレクトリの複数セッションを区別）
    @Published private(set) var sessionOutputs: [Int: String] = [:]

    // MARK: - Private Properties

    /// FileManager
    private let fileManager = FileManager.default

    /// ISO 8601日付フォーマッター
    private let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    // MARK: - Singleton

    /// 共有インスタンス
    static let shared = ClaudeSessionDataService()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public Methods

    /// 指定したPIDの出力を取得
    /// - Parameter pid: プロセスID
    /// - Returns: 出力文字列（なければnil）
    func getOutput(for pid: Int) -> String? {
        sessionOutputs[pid]
    }

    /// セッションリストの出力を更新
    /// - Parameter sessions: 更新対象のセッションリスト
    func refreshOutputs(for sessions: [Session]) {
        // 同じディレクトリのセッションをグループ化して処理
        // これにより、同一ディレクトリの複数セッションを正しくマッチできる
        let groupedSessions = Dictionary(grouping: sessions) { $0.workingDirectory }

        for (workingDir, sessionsInDir) in groupedSessions {
            if sessionsInDir.count == 1 {
                // 単一セッションの場合は従来通り処理
                refreshOutput(for: sessionsInDir[0])
            } else {
                // 複数セッションの場合は一括でマッチング
                refreshOutputsForMultipleSessions(sessionsInDir, workingDirectory: workingDir)
            }
        }
    }

    /// 同一ディレクトリの複数セッションの出力を更新
    /// - Parameters:
    ///   - sessions: 更新対象のセッションリスト（同じディレクトリ）
    ///   - workingDirectory: 作業ディレクトリ
    private func refreshOutputsForMultipleSessions(_ sessions: [Session], workingDirectory: String) {
        print("[ClaudeSessionDataService] Refreshing multiple sessions for: \(workingDirectory)")
        print("[ClaudeSessionDataService] Session count: \(sessions.count)")

        // セッションをプロセス起動時刻順にソート（古い順）
        let sortedSessions = sessions.sorted { $0.processInfo.launchTime < $1.processInfo.launchTime }

        // アクティブなセッションエントリを取得（JSONLファイルの更新時刻順）
        let activeEntries = findActiveSessionEntries(
            for: workingDirectory,
            count: sessions.count
        )

        print("[ClaudeSessionDataService] Active entries found: \(activeEntries.count)")

        // プロセス起動順とセッション更新順でマッチング
        for (index, session) in sortedSessions.enumerated() {
            if index < activeEntries.count {
                let entry = activeEntries[index]
                print("[ClaudeSessionDataService] Matching PID \(session.processInfo.pid) to session \(entry.sessionId)")
                applySessionEntry(entry, to: session, workingDirectory: workingDirectory)
            } else {
                // マッチするエントリがない場合は従来の方法でフォールバック
                print("[ClaudeSessionDataService] No entry for PID \(session.processInfo.pid), using fallback")
                refreshOutput(for: session)
            }
        }
    }

    /// アクティブなセッションエントリを取得（JSONLファイルの更新時刻順）
    /// - Parameters:
    ///   - workingDirectory: 作業ディレクトリ
    ///   - count: 取得する最大数
    /// - Returns: アクティブなセッションエントリ（更新時刻の古い順）
    private func findActiveSessionEntries(for workingDirectory: String, count: Int) -> [SessionEntry] {
        let indexPath = PathFormatter.claudeSessionIndexPath(for: workingDirectory)
        let projectDir = PathFormatter.claudeProjectDirectory(for: workingDirectory)

        guard fileManager.fileExists(atPath: indexPath),
              let data = fileManager.contents(atPath: indexPath) else {
            return []
        }

        do {
            let index = try JSONDecoder().decode(SessionIndex.self, from: data)

            // 作業ディレクトリに一致するエントリをフィルタリング
            // "User Exited" で始まるセッションは除外（Claude Code終了時に自動生成される空セッション）
            let matchingEntries = index.entries.filter { entry in
                entry.projectPath == workingDirectory &&
                !(entry.summary?.hasPrefix("User Exited") ?? false)
            }

            // 各エントリのJSONLファイルの実際の更新時刻を取得
            var entriesWithMtime: [(entry: SessionEntry, mtime: Date)] = []

            for entry in matchingEntries {
                let jsonlPath = "\(projectDir)/\(entry.sessionId).jsonl"
                if let attrs = try? fileManager.attributesOfItem(atPath: jsonlPath),
                   let mtime = attrs[.modificationDate] as? Date {
                    entriesWithMtime.append((entry, mtime))
                }
            }

            // 更新時刻の新しい順にソートして上位N件を取得
            let sortedEntries = entriesWithMtime
                .sorted { $0.mtime > $1.mtime }
                .prefix(count)

            // プロセス起動順とマッチするため、更新時刻の古い順に戻す
            let result = sortedEntries.sorted { $0.mtime < $1.mtime }.map { $0.entry }

            for (i, e) in sortedEntries.enumerated() {
                print("[ClaudeSessionDataService] Active entry \(i): \(e.entry.sessionId), mtime: \(e.mtime)")
            }

            return result
        } catch {
            print("[ClaudeSessionDataService] Failed to decode sessions-index.json: \(error)")
            return []
        }
    }

    /// セッションエントリを適用
    /// - Parameters:
    ///   - entry: セッションエントリ
    ///   - session: 適用先のセッション
    ///   - workingDirectory: 作業ディレクトリ
    private func applySessionEntry(_ entry: SessionEntry, to session: Session, workingDirectory: String) {
        // セッションメタデータを設定
        session.summary = entry.summary
        session.firstPrompt = entry.firstPrompt
        print("[ClaudeSessionDataService] Applied summary: \(entry.summary ?? "nil")")

        // 対応するJSONLファイルから出力を取得
        let output = parseJSONLFile(for: workingDirectory, sessionId: entry.sessionId)
        if !output.isEmpty {
            sessionOutputs[session.processInfo.pid] = output
            session.claudeOutput = output
        }
    }

    /// 埋め込みセッションの出力を更新
    /// - Parameter session: 更新対象の埋め込みセッション
    func refreshOutput(for session: EmbeddedTerminalSession) {
        let workingDir = session.workingDirectory.path
        let sessionCreatedTime = session.createdAt
        print("[ClaudeSessionDataService] Refreshing embedded session output for: \(workingDir)")

        // セッションインデックスを読み込み
        if let matchedEntry = findMatchingSessionEntry(for: workingDir, processLaunchTime: sessionCreatedTime) {
            print("[ClaudeSessionDataService] Found embedded session ID: \(matchedEntry.sessionId)")

            // セッションメタデータを設定
            session.summary = matchedEntry.summary
            print("[ClaudeSessionDataService] Embedded summary: \(matchedEntry.summary ?? "nil")")
        } else {
            // フォールバック: sessions-index.jsonがない場合、JSONLファイルから直接取得
            print("[ClaudeSessionDataService] No session entry found for embedded, trying fallback")
            refreshOutputWithFallback(for: session)
        }
    }

    /// 埋め込みセッションのフォールバック
    /// - Parameter session: 更新対象の埋め込みセッション
    private func refreshOutputWithFallback(for session: EmbeddedTerminalSession) {
        let workingDir = session.workingDirectory.path
        let sessionCreatedTime = session.createdAt
        let projectDir = PathFormatter.claudeProjectDirectory(for: workingDir)

        guard fileManager.fileExists(atPath: projectDir) else {
            return
        }

        do {
            let contents = try fileManager.contentsOfDirectory(atPath: projectDir)
            let jsonlFiles = contents.filter { $0.hasSuffix(".jsonl") }

            guard !jsonlFiles.isEmpty else {
                return
            }

            // JSONLファイルの更新時刻を取得し、セッション作成時刻に最も近いものを選択
            var bestMatch: (file: String, mtime: Date)?
            var smallestDiff: TimeInterval = .greatestFiniteMagnitude

            for jsonlFile in jsonlFiles {
                let filePath = "\(projectDir)/\(jsonlFile)"
                if let attrs = try? fileManager.attributesOfItem(atPath: filePath),
                   let mtime = attrs[.modificationDate] as? Date {
                    let diff = abs(mtime.timeIntervalSince(sessionCreatedTime))

                    if diff < smallestDiff {
                        smallestDiff = diff
                        bestMatch = (jsonlFile, mtime)
                    }
                }
            }

            guard let match = bestMatch else {
                return
            }

            let sessionId = String(match.file.dropLast(6)) // Remove ".jsonl"

            // JSONLファイルから最初のユーザープロンプトを取得してサマリーとして使用
            let (firstPrompt, _) = parseJSONLFileWithFirstPrompt(for: workingDir, sessionId: sessionId)

            if let prompt = firstPrompt {
                let truncatedPrompt = truncateText(prompt, maxLength: 100)
                session.summary = truncatedPrompt
            }
        } catch {
            print("[ClaudeSessionDataService] Fallback error for embedded: \(error)")
        }
    }

    /// 単一セッションの出力を更新
    /// - Parameter session: 更新対象のセッション
    func refreshOutput(for session: Session) {
        let workingDir = session.workingDirectory
        let processLaunchTime = session.processInfo.launchTime
        print("[ClaudeSessionDataService] Refreshing output for: \(workingDir)")
        print("[ClaudeSessionDataService] Process launch time: \(processLaunchTime)")

        // セッションインデックスを読み込み（プロセス起動時刻を考慮）
        if let matchedEntry = findMatchingSessionEntry(for: workingDir, processLaunchTime: processLaunchTime) {
            print("[ClaudeSessionDataService] Found session ID: \(matchedEntry.sessionId)")

            // セッションメタデータを設定
            session.summary = matchedEntry.summary
            session.firstPrompt = matchedEntry.firstPrompt
            print("[ClaudeSessionDataService] Summary: \(matchedEntry.summary ?? "nil")")
            print("[ClaudeSessionDataService] First prompt: \(matchedEntry.firstPrompt ?? "nil")")

            // 対応するJSONLファイルから出力を取得
            let output = parseJSONLFile(for: workingDir, sessionId: matchedEntry.sessionId)
            print("[ClaudeSessionDataService] Output length: \(output.count)")
            if !output.isEmpty {
                sessionOutputs[session.processInfo.pid] = output
                session.claudeOutput = output
                print("[ClaudeSessionDataService] Updated output for session")
            }
        } else {
            // フォールバック: sessions-index.jsonがない場合、JSONLファイルから直接取得
            print("[ClaudeSessionDataService] No session entry found, trying fallback for: \(workingDir)")
            refreshOutputWithFallback(for: session)
        }
    }

    /// フォールバック: sessions-index.jsonがない場合にJSONLファイルから直接情報を取得
    /// - Parameter session: 更新対象のセッション
    private func refreshOutputWithFallback(for session: Session) {
        let workingDir = session.workingDirectory
        let processLaunchTime = session.processInfo.launchTime
        let projectDir = PathFormatter.claudeProjectDirectory(for: workingDir)

        print("[ClaudeSessionDataService] Fallback: Looking for JSONL files in: \(projectDir)")

        // プロジェクトディレクトリ内のJSONLファイルを検索
        guard fileManager.fileExists(atPath: projectDir) else {
            print("[ClaudeSessionDataService] Fallback: Project directory does not exist")
            return
        }

        do {
            let contents = try fileManager.contentsOfDirectory(atPath: projectDir)
            let jsonlFiles = contents.filter { $0.hasSuffix(".jsonl") }
            print("[ClaudeSessionDataService] Fallback: Found \(jsonlFiles.count) JSONL files")

            guard !jsonlFiles.isEmpty else {
                print("[ClaudeSessionDataService] Fallback: No JSONL files found")
                return
            }

            // JSONLファイルの更新時刻を取得し、プロセス起動時刻に最も近いものを選択
            var bestMatch: (file: String, mtime: Date)?
            var smallestDiff: TimeInterval = .greatestFiniteMagnitude

            for jsonlFile in jsonlFiles {
                let filePath = "\(projectDir)/\(jsonlFile)"
                if let attrs = try? fileManager.attributesOfItem(atPath: filePath),
                   let mtime = attrs[.modificationDate] as? Date {
                    let diff = abs(mtime.timeIntervalSince(processLaunchTime))
                    print("[ClaudeSessionDataService] Fallback: \(jsonlFile) mtime=\(mtime), diff=\(diff)s")

                    if diff < smallestDiff {
                        smallestDiff = diff
                        bestMatch = (jsonlFile, mtime)
                    }
                }
            }

            guard let match = bestMatch else {
                print("[ClaudeSessionDataService] Fallback: Could not determine best matching JSONL file")
                return
            }

            let sessionId = String(match.file.dropLast(6)) // Remove ".jsonl"
            print("[ClaudeSessionDataService] Fallback: Best match: \(sessionId) with diff=\(smallestDiff)s")

            // JSONLファイルから最初のユーザープロンプトを取得してサマリーとして使用
            let (firstPrompt, output) = parseJSONLFileWithFirstPrompt(for: workingDir, sessionId: sessionId)

            if let prompt = firstPrompt {
                // 最初のプロンプトをサマリーとして使用（長い場合は切り詰め）
                let truncatedPrompt = truncateText(prompt, maxLength: 100)
                session.summary = truncatedPrompt
                session.firstPrompt = prompt
                print("[ClaudeSessionDataService] Fallback: Set summary from first prompt: \(truncatedPrompt)")
            }

            if !output.isEmpty {
                sessionOutputs[session.processInfo.pid] = output
                session.claudeOutput = output
                print("[ClaudeSessionDataService] Fallback: Updated output for session")
            }
        } catch {
            print("[ClaudeSessionDataService] Fallback: Error reading project directory: \(error)")
        }
    }

    /// JSONLファイルを解析して最初のユーザープロンプトと最新のassistant出力を取得
    /// - Parameters:
    ///   - workingDirectory: 作業ディレクトリ
    ///   - sessionId: セッションID
    /// - Returns: (最初のユーザープロンプト, 最新の出力) のタプル
    private func parseJSONLFileWithFirstPrompt(for workingDirectory: String, sessionId: String) -> (firstPrompt: String?, output: String) {
        let projectDir = PathFormatter.claudeProjectDirectory(for: workingDirectory)
        let jsonlPath = "\(projectDir)/\(sessionId).jsonl"

        guard fileManager.fileExists(atPath: jsonlPath),
              let content = fileManager.contents(atPath: jsonlPath),
              let contentString = String(data: content, encoding: .utf8) else {
            return (nil, "")
        }

        let lines = contentString.components(separatedBy: "\n")
        var firstUserPrompt: String?
        var lastAssistantTexts: [String] = []

        // 最初から順に読んで最初のユーザープロンプトを取得
        for line in lines {
            guard !line.isEmpty, let data = line.data(using: .utf8) else { continue }

            do {
                let message = try JSONDecoder().decode(JSONLMessage.self, from: data)

                // 最初のuserメッセージを取得
                if firstUserPrompt == nil && message.type == "human" {
                    if let contents = message.message?.content {
                        for block in contents {
                            if block.type == "text", let text = block.text, !text.isEmpty {
                                firstUserPrompt = text
                                break
                            }
                        }
                    }
                }
            } catch {
                continue
            }

            // 最初のプロンプトが見つかったら終了
            if firstUserPrompt != nil {
                break
            }
        }

        // 最後から順に読んで最新のassistant出力を取得
        for line in lines.reversed() {
            guard !line.isEmpty, let data = line.data(using: .utf8) else { continue }

            do {
                let message = try JSONDecoder().decode(JSONLMessage.self, from: data)

                if message.type == "assistant" {
                    if let contents = message.message?.content {
                        for block in contents {
                            if block.type == "text", let text = block.text, !text.isEmpty {
                                lastAssistantTexts.insert(text, at: 0)
                            }
                        }
                    }

                    if !lastAssistantTexts.isEmpty {
                        break
                    }
                }
            } catch {
                continue
            }
        }

        let combinedOutput = lastAssistantTexts.joined(separator: "\n")
        let limitedOutput = limitOutputLines(combinedOutput, maxLines: Constants.ClaudeCodeData.maxOutputLines)

        return (firstUserPrompt, limitedOutput)
    }

    /// テキストを指定した長さに切り詰める
    /// - Parameters:
    ///   - text: 元のテキスト
    ///   - maxLength: 最大文字数
    /// - Returns: 切り詰められたテキスト
    private func truncateText(_ text: String, maxLength: Int) -> String {
        // 改行を空白に置換して1行にする
        let singleLine = text.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if singleLine.count <= maxLength {
            return singleLine
        }
        return String(singleLine.prefix(maxLength - 3)) + "..."
    }

    // MARK: - Private Methods

    /// プロセス起動時刻を考慮してマッチするセッションエントリを取得
    /// - Parameters:
    ///   - workingDirectory: 作業ディレクトリ
    ///   - processLaunchTime: プロセスの起動時刻
    /// - Returns: マッチするセッションエントリ（なければnil）
    private func findMatchingSessionEntry(for workingDirectory: String, processLaunchTime: Date) -> SessionEntry? {
        let indexPath = PathFormatter.claudeSessionIndexPath(for: workingDirectory)
        print("[ClaudeSessionDataService] Index path: \(indexPath)")
        print("[ClaudeSessionDataService] Working dir: \(workingDirectory)")
        print("[ClaudeSessionDataService] File exists: \(fileManager.fileExists(atPath: indexPath))")

        guard fileManager.fileExists(atPath: indexPath),
              let data = fileManager.contents(atPath: indexPath) else {
            print("[ClaudeSessionDataService] Could not read index file")
            return nil
        }

        do {
            let index = try JSONDecoder().decode(SessionIndex.self, from: data)
            print("[ClaudeSessionDataService] Entries count: \(index.entries.count)")

            // 作業ディレクトリに一致するエントリをフィルタリング
            // "User Exited" で始まるセッションは除外（Claude Code終了時に自動生成される空セッション）
            let matchingEntries = index.entries.filter { entry in
                entry.projectPath == workingDirectory &&
                !(entry.summary?.hasPrefix("User Exited") ?? false)
            }

            print("[ClaudeSessionDataService] Matching entries for projectPath: \(matchingEntries.count)")

            // 一致するエントリがない場合はnilを返す
            guard !matchingEntries.isEmpty else {
                print("[ClaudeSessionDataService] No matching entries found")
                return nil
            }

            // 一致するエントリが1つだけの場合はそれを返す
            if matchingEntries.count == 1 {
                let entry = matchingEntries[0]
                print("[ClaudeSessionDataService] Single match: \(entry.sessionId)")
                return entry
            }

            // 複数のエントリがある場合、プロセス起動時刻に最も近いものを選択
            // createdタイムスタンプ（セッション作成時刻）を使用
            let processLaunchTimeMs = Int64(processLaunchTime.timeIntervalSince1970 * 1000)
            print("[ClaudeSessionDataService] Process launch time (ms): \(processLaunchTimeMs)")

            var bestMatch: SessionEntry?
            var smallestDiff: Int64 = Int64.max

            for entry in matchingEntries {
                // createdを優先（ISO 8601形式）
                if let createdString = entry.created,
                   let createdDate = iso8601Formatter.date(from: createdString) {
                    let createdMs = Int64(createdDate.timeIntervalSince1970 * 1000)
                    let diff = abs(createdMs - processLaunchTimeMs)
                    print("[ClaudeSessionDataService] Entry \(entry.sessionId): created=\(createdString), createdMs=\(createdMs), diff=\(diff)ms")

                    if diff < smallestDiff {
                        smallestDiff = diff
                        bestMatch = entry
                    }
                } else if let fileMtime = entry.fileMtime {
                    // createdがない場合はfileMtimeにフォールバック
                    let diff = abs(fileMtime - processLaunchTimeMs)
                    print("[ClaudeSessionDataService] Entry \(entry.sessionId): fileMtime=\(fileMtime), diff=\(diff)ms (fallback)")

                    if diff < smallestDiff {
                        smallestDiff = diff
                        bestMatch = entry
                    }
                }
            }

            // マッチが見つかった場合
            if let match = bestMatch {
                print("[ClaudeSessionDataService] Best match: \(match.sessionId) with diff=\(smallestDiff)ms")
                return match
            }

            // タイムスタンプがない場合は最新のエントリを返す（フォールバック）
            print("[ClaudeSessionDataService] No timestamp available, using last matching entry")
            return matchingEntries.last
        } catch {
            print("[ClaudeSessionDataService] Failed to decode sessions-index.json: \(error)")
            return nil
        }
    }

    /// JSONLファイルを解析して最新のassistant出力を取得
    /// - Parameters:
    ///   - workingDirectory: 作業ディレクトリ
    ///   - sessionId: セッションID
    /// - Returns: 整形された出力文字列
    private func parseJSONLFile(for workingDirectory: String, sessionId: String) -> String {
        let projectDir = PathFormatter.claudeProjectDirectory(for: workingDirectory)
        let jsonlPath = "\(projectDir)/\(sessionId).jsonl"
        print("[ClaudeSessionDataService] JSONL path: \(jsonlPath)")
        print("[ClaudeSessionDataService] JSONL exists: \(fileManager.fileExists(atPath: jsonlPath))")

        guard fileManager.fileExists(atPath: jsonlPath),
              let content = fileManager.contents(atPath: jsonlPath),
              let contentString = String(data: content, encoding: .utf8) else {
            print("[ClaudeSessionDataService] Could not read JSONL file")
            return ""
        }

        // 各行を解析して最新のassistant出力を収集
        let lines = contentString.components(separatedBy: "\n")
        print("[ClaudeSessionDataService] Total lines: \(lines.count)")
        var lastAssistantTexts: [String] = []
        var assistantLineCount = 0

        for line in lines.reversed() {
            guard !line.isEmpty else { continue }

            if let data = line.data(using: .utf8) {
                do {
                    let message = try JSONDecoder().decode(JSONLMessage.self, from: data)

                    // assistantのメッセージを取得
                    if message.type == "assistant" {
                        assistantLineCount += 1
                        if let contents = message.message?.content {
                            for block in contents {
                                // textタイプのみ取得（thinkingは除外）
                                if block.type == "text", let text = block.text, !text.isEmpty {
                                    lastAssistantTexts.insert(text, at: 0)
                                }
                            }
                        }

                        // 最新の出力を見つけたら終了
                        if !lastAssistantTexts.isEmpty {
                            break
                        }
                    }
                } catch {
                    // パースエラーは無視して続行
                    continue
                }
            }
        }

        print("[ClaudeSessionDataService] Assistant lines found: \(assistantLineCount)")
        print("[ClaudeSessionDataService] Text blocks found: \(lastAssistantTexts.count)")

        // 出力を結合して行数を制限
        let combinedOutput = lastAssistantTexts.joined(separator: "\n")
        return limitOutputLines(combinedOutput, maxLines: Constants.ClaudeCodeData.maxOutputLines)
    }

    /// 出力を指定行数に制限
    /// - Parameters:
    ///   - output: 元の出力
    ///   - maxLines: 最大行数
    /// - Returns: 制限された出力
    private func limitOutputLines(_ output: String, maxLines: Int) -> String {
        let lines = output.components(separatedBy: "\n")
        if lines.count <= maxLines {
            return output
        }
        // 最後のn行を取得
        let lastLines = Array(lines.suffix(maxLines))
        return lastLines.joined(separator: "\n")
    }
}
