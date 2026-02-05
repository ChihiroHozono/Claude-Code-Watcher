import SwiftUI

/// システム全体のリソース使用率を表示するView
/// Mac全体のCPU/メモリ使用率をResourceBarViewを使って表示
struct SystemResourceView: View {

    // MARK: - Properties

    /// CPU使用率（%）
    let cpuUsage: Double

    /// メモリ使用率（%）
    let memoryUsage: Double

    // MARK: - Body

    var body: some View {
        HStack(spacing: 16) {
            ResourceBarView.cpu(usage: cpuUsage)
            ResourceBarView.memory(usage: memoryUsage)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 8) {
        SystemResourceView(cpuUsage: 25.5, memoryUsage: 65.2)
        SystemResourceView(cpuUsage: 85.0, memoryUsage: 92.0)
    }
    .frame(width: 320)
    .padding()
}
