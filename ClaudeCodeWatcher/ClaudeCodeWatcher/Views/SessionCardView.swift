import SwiftUI

/// セッションカードView
/// 状態インジケーター、プロジェクト名、パス、経過時間、出力を表示
struct SessionCardView: View {

    // MARK: - Properties

    /// 表示するセッション
    @ObservedObject var session: Session

    /// 選択されているかどうか
    let isSelected: Bool

    /// 選択時のコールバック
    let onSelect: () -> Void

    /// ピン留めトグルのアクション
    let onTogglePin: () -> Void

    /// メモ更新のアクション
    let onUpdateMemo: (String) -> Void

    /// コンパクトモード（セクション内表示用：プロジェクト名、パス、出力を非表示）
    var isCompact: Bool = false

    /// ホバー状態
    @State private var isHovered = false

    // MARK: - Computed Properties

    /// 背景色
    private var backgroundColor: Color {
        if isSelected {
            // 選択状態は青色でハイライト
            return Color.accentColor.opacity(0.15)
        } else if session.recentlyCompleted {
            // 完了したセッションは緑色でハイライト
            return Color.green.opacity(0.15)
        } else if session.state == .running {
            // 実行中は薄いオレンジ
            return Color.orange.opacity(0.08)
        } else if isHovered {
            return Color.gray.opacity(0.1)
        }
        return Color.clear
    }

    /// ボーダー色
    private var borderColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.5)
        } else if session.recentlyCompleted {
            return Color.green.opacity(0.5)
        } else if session.state == .running {
            return Color.orange.opacity(0.3)
        }
        return Color.clear
    }

    /// 状態テキスト
    private var statusText: String {
        switch session.state {
        case .running:
            return "実行中..."
        case .waiting:
            return "入力待ち"
        case .idle:
            return "完了"
        case .terminated:
            return "終了"
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 上部: 状態インジケーターと状態バッジ（コンパクト時はプロジェクト名を非表示）
            HStack(alignment: .center, spacing: 8) {
                // 状態インジケーター（大きめ）
                Circle()
                    .fill(session.state.color)
                    .frame(width: 10, height: 10)

                // プロジェクト名（コンパクトモードでは非表示）
                if !isCompact {
                    Text(session.projectName)
                        .scaledFont(size: 14, weight: .semibold)
                        .lineLimit(1)
                }

                if session.isPinned {
                    Image(systemName: "pin.fill")
                        .scaledFont(size: 10)
                        .foregroundColor(.orange)
                }

                Spacer()

                // ターミナルアプリ表示（コンパクト時はヘッダー行に移動）
                if isCompact, let terminalApp = session.terminalApp {
                    Text(terminalApp.displayName)
                        .scaledFont(size: 9)
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(terminalAppColor(terminalApp))
                        .cornerRadius(4)
                }

                // 状態バッジ
                statusBadge
            }

            // パス表示とターミナル情報（コンパクトモードでは非表示）
            if !isCompact {
                HStack(spacing: 4) {
                    Text(session.shortPath)
                        .scaledFont(size: 11)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Spacer()

                    // ターミナルアプリ表示
                    if let terminalApp = session.terminalApp {
                        Text(terminalApp.displayName)
                            .scaledFont(size: 9)
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(terminalAppColor(terminalApp))
                            .cornerRadius(4)
                    }
                }
            }

            // セッションサマリー表示（作業内容の識別用）
            if let summary = session.summary, !summary.isEmpty {
                sessionSummaryView(summary: summary)
            }

            // メモ表示（存在する場合）
            if let memo = session.memo, !memo.isEmpty {
                Text(memo)
                    .scaledFont(size: 11)
                    .foregroundColor(.secondary)
                    .italic()
                    .lineLimit(1)
            }

            // Claude Code出力プレビュー（コンパクトモードでは非表示）
            if !isCompact && !session.claudeOutput.isEmpty {
                claudeOutputPreview
            }

            // 入力待ち状態の場合: クイック入力UI
            if session.state == .waiting {
                QuickInputView(session: session)
            }

            // 完了時のアクションエリア（コンパクトモードでは非表示）
            if !isCompact && session.recentlyCompleted {
                completedActionArea
            }

            // 実行中の場合: 経過時間
            if session.state == .running {
                HStack {
                    Image(systemName: "clock")
                        .scaledFont(size: 10)
                        .foregroundColor(.secondary)
                    ElapsedTimeView(startTime: session.processInfo.launchTime)
                        .scaledFont(size: 11)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(borderColor, lineWidth: isSelected ? 2 : (session.recentlyCompleted ? 2 : 1))
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onSelect()
        }
        .contextMenu {
            SessionContextMenu(
                session: session,
                onTogglePin: onTogglePin,
                onUpdateMemo: onUpdateMemo
            )
        }
    }

    // MARK: - Subviews

    /// 状態バッジ
    @ViewBuilder
    private var statusBadge: some View {
        if session.recentlyCompleted {
            // 完了バッジ（目立つ）
            Text("✓ 完了")
                .scaledFont(size: 11, weight: .bold)
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.green)
                .cornerRadius(4)
        } else if session.state == .running {
            // 実行中バッジ
            HStack(spacing: 4) {
                ProgressView()
                    .scaleEffect(0.5)
                    .frame(width: 12, height: 12)
                Text("実行中")
                    .scaledFont(size: 10)
            }
            .foregroundColor(.orange)
        } else {
            // 経過時間
            ElapsedTimeView(startTime: session.processInfo.launchTime)
                .scaledFont(size: 11)
                .foregroundColor(.secondary)
        }
    }

    /// セッションサマリー表示
    /// - Parameter summary: サマリーテキスト
    private func sessionSummaryView(summary: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "text.bubble")
                .scaledFont(size: 10)
                .foregroundColor(.blue)

            Text(summary)
                .scaledFont(size: 11, weight: .medium)
                .foregroundColor(.primary.opacity(0.9))
                .lineLimit(2)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue.opacity(0.08))
        .cornerRadius(6)
    }

    /// Claude Code出力プレビュー
    private var claudeOutputPreview: some View {
        Text(session.claudeOutput)
            .scaledFont(size: 10, design: .monospaced)
            .foregroundColor(.primary.opacity(0.8))
            .lineLimit(Constants.ClaudeCodeData.maxOutputLines)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(6)
    }

    /// 完了時のアクションエリア
    private var completedActionArea: some View {
        HStack(spacing: 12) {
            // ターミナルを開くボタン
            Button {
                activateTerminal()
                session.clearCompletedFlag()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "terminal")
                    Text("結果を確認")
                }
                .scaledFont(size: 12, weight: .medium)
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.green)
                .cornerRadius(6)
            }
            .buttonStyle(BorderlessButtonStyle())

            // 確認済みボタン
            Button {
                session.clearCompletedFlag()
            } label: {
                Text("確認済み")
                    .scaledFont(size: 11)
                    .foregroundColor(.secondary)
            }
            .buttonStyle(BorderlessButtonStyle())

            Spacer()
        }
        .padding(.top, 4)
    }

    // MARK: - Private Methods

    /// ターミナルをアクティブにする
    private func activateTerminal() {
        TerminalIntegrationService.shared.activateTerminal(for: session)
    }

    /// ターミナルアプリに対応する色を返す
    private func terminalAppColor(_ app: TerminalApp) -> Color {
        switch app {
        case .terminal:
            return Color.gray
        case .warp:
            return Color.purple
        case .cursor:
            return Color.blue
        case .iterm2:
            return Color.green
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 16) {
        // 実行中
        SessionCardView(
            session: {
                let s = Session(
                    processInfo: ProcessInfo(
                        pid: 12345,
                        processName: "claude",
                        parentPid: 1234,
                        cpuUsage: 25.5,
                        memoryUsage: 128.0
                    ),
                    workingDirectory: "/Users/user/Projects/my-project",
                    state: .running
                )
                return s
            }(),
            isSelected: false,
            onSelect: {},
            onTogglePin: {},
            onUpdateMemo: { _ in }
        )

        // 選択状態
        SessionCardView(
            session: {
                let s = Session(
                    processInfo: ProcessInfo(
                        pid: 12346,
                        processName: "claude",
                        parentPid: 1234,
                        cpuUsage: 0.1,
                        memoryUsage: 100.0
                    ),
                    workingDirectory: "/Users/user/Projects/selected-project",
                    state: .idle
                )
                return s
            }(),
            isSelected: true,
            onSelect: {},
            onTogglePin: {},
            onUpdateMemo: { _ in }
        )

        // 完了
        SessionCardView(
            session: {
                let s = Session(
                    processInfo: ProcessInfo(
                        pid: 12347,
                        processName: "claude",
                        parentPid: 1234,
                        cpuUsage: 0.1,
                        memoryUsage: 100.0
                    ),
                    workingDirectory: "/Users/user/Projects/completed-project",
                    state: .idle
                )
                s.markAsCompleted()
                return s
            }(),
            isSelected: false,
            onSelect: {},
            onTogglePin: {},
            onUpdateMemo: { _ in }
        )
    }
    .frame(width: 350)
    .padding()
}
