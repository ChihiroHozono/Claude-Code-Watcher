import Foundation

/// プレビュー用のモックデータ
enum MockData {

    // MARK: - Sample Sessions

    /// サンプルセッション一覧
    static var sampleSessions: [Session] {
        [runningSample, waitingSample, idleSample, pinnedSample, memoSample]
    }

    /// Running状態のサンプルセッション
    static var runningSample: Session {
        Session(
            processInfo: ProcessInfo(
                pid: 12345,
                processName: "claude",
                parentPid: 1234,
                launchTime: Date().addingTimeInterval(-3600), // 1時間前
                cpuUsage: 25.5,
                memoryUsage: 128.0
            ),
            workingDirectory: "/Users/user/Projects/my-awesome-project",
            state: .running,
            output: "Building project...\nCompiling files...\n[=========>          ] 50%"
        )
    }

    /// Waiting状態のサンプルセッション
    static var waitingSample: Session {
        Session(
            processInfo: ProcessInfo(
                pid: 12346,
                processName: "claude",
                parentPid: 1234,
                launchTime: Date().addingTimeInterval(-1800), // 30分前
                cpuUsage: 0.1,
                memoryUsage: 96.0
            ),
            workingDirectory: "/Users/user/Projects/waiting-project",
            state: .waiting,
            output: "Waiting for user input...\n? Please enter your choice:"
        )
    }

    /// Idle状態のサンプルセッション
    static var idleSample: Session {
        Session(
            processInfo: ProcessInfo(
                pid: 12347,
                processName: "claude",
                parentPid: 1234,
                launchTime: Date().addingTimeInterval(-7200), // 2時間前
                cpuUsage: 0.0,
                memoryUsage: 64.0
            ),
            workingDirectory: "/Users/user/Projects/idle-project",
            state: .idle,
            output: "Task completed."
        )
    }

    /// ピン留めされたサンプルセッション
    static var pinnedSample: Session {
        let session = Session(
            processInfo: ProcessInfo(
                pid: 12348,
                processName: "claude",
                parentPid: 1234,
                launchTime: Date().addingTimeInterval(-600), // 10分前
                cpuUsage: 12.0,
                memoryUsage: 150.0
            ),
            workingDirectory: "/Users/user/Projects/important-project",
            state: .running,
            output: "Processing important task..."
        )
        session.isPinned = true
        return session
    }

    /// メモ付きのサンプルセッション
    static var memoSample: Session {
        let session = Session(
            processInfo: ProcessInfo(
                pid: 12349,
                processName: "claude",
                parentPid: 1234,
                launchTime: Date().addingTimeInterval(-4500), // 75分前
                cpuUsage: 5.0,
                memoryUsage: 110.0
            ),
            workingDirectory: "/Users/user/Projects/bugfix-project",
            state: .running,
            output: "Running tests...\nAll tests passed!"
        )
        session.memo = "バグ修正中 - Issue #123"
        return session
    }

    // MARK: - Sample Process Info

    /// サンプルプロセス情報
    static var sampleProcessInfo: ProcessInfo {
        ProcessInfo(
            pid: 99999,
            processName: "claude",
            parentPid: 1,
            launchTime: Date(),
            cpuUsage: 10.0,
            memoryUsage: 100.0
        )
    }

    // MARK: - Sample Session Memo

    /// サンプルセッションメモ
    static var sampleSessionMemo: SessionMemo {
        SessionMemo(
            path: "/Users/user/Projects/sample-project",
            memoText: "Sample memo text",
            label: .bugFix
        )
    }
}
