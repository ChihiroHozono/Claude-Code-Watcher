import SwiftUI

/// ポップオーバーフッターView
/// セッション総数と最終更新時刻を表示
struct FooterView: View {

    // MARK: - Properties

    /// セッション数
    let sessionCount: Int

    /// 最終更新時刻
    let lastUpdated: Date

    // MARK: - Body

    /// アプリバージョン
    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "v\(version)(\(build))"
    }

    var body: some View {
        HStack {
            // セッション数
            Text("\(sessionCount) sessions")
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            Spacer()

            // 最終更新時刻 + バージョン
            Text("Updated: \(TimeFormatter.formatTime(lastUpdated)) | \(appVersion)")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Preview

#Preview {
    FooterView(sessionCount: 3, lastUpdated: Date())
        .frame(width: 320)
}
