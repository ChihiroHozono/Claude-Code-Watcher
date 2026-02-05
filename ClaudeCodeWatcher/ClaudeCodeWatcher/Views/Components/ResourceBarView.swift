import SwiftUI

/// リソース使用率を表示するバーView
/// CPU/メモリ使用率をプログレスバーで表示
struct ResourceBarView: View {

    // MARK: - Properties

    /// リソース種別
    enum ResourceType {
        case cpu
        case memory

        var label: String {
            switch self {
            case .cpu:
                return "CPU"
            case .memory:
                return "MEM"
            }
        }

        var icon: String {
            switch self {
            case .cpu:
                return "cpu"
            case .memory:
                return "memorychip"
            }
        }
    }

    /// リソース種別
    let type: ResourceType

    /// 使用率（0-100）
    let usage: Double

    /// 警告閾値（デフォルト: 80%）
    var warningThreshold: Double = 80.0

    /// 危険閾値（デフォルト: 90%）
    var dangerThreshold: Double = 90.0

    // MARK: - Computed Properties

    /// 使用率に応じた色
    private var barColor: Color {
        if usage >= dangerThreshold {
            return .red
        } else if usage >= warningThreshold {
            return .orange
        } else {
            return .green
        }
    }

    /// フォーマット済みの使用率
    private var formattedUsage: String {
        String(format: "%.1f%%", usage)
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: 4) {
            // アイコン
            Image(systemName: type.icon)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
                .frame(width: 12)

            // ラベル
            Text(type.label)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 24, alignment: .leading)

            // プログレスバー
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // 背景
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.gray.opacity(0.2))

                    // 進捗
                    RoundedRectangle(cornerRadius: 2)
                        .fill(barColor)
                        .frame(width: geometry.size.width * min(usage / 100.0, 1.0))
                }
            }
            .frame(height: 6)

            // 使用率テキスト
            Text(formattedUsage)
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
    }
}

// MARK: - Convenience Initializers

extension ResourceBarView {
    /// CPU使用率バーを作成
    /// - Parameter usage: CPU使用率（%）
    static func cpu(usage: Double) -> ResourceBarView {
        ResourceBarView(type: .cpu, usage: usage)
    }

    /// メモリ使用率バーを作成
    /// - Parameter usage: メモリ使用率（%）
    static func memory(usage: Double) -> ResourceBarView {
        ResourceBarView(type: .memory, usage: usage)
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 12) {
        ResourceBarView.cpu(usage: 25.5)
        ResourceBarView.cpu(usage: 75.0)
        ResourceBarView.cpu(usage: 85.0)
        ResourceBarView.cpu(usage: 95.0)

        Divider()

        ResourceBarView.memory(usage: 50.0)
        ResourceBarView.memory(usage: 82.0)
        ResourceBarView.memory(usage: 92.0)
    }
    .frame(width: 200)
    .padding()
}
