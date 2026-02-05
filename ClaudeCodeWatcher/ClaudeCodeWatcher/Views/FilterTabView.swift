import SwiftUI

/// フィルタータブView
/// All/Active/Waiting/Idleの4つのセグメントを提供
struct FilterTabView: View {

    // MARK: - Properties

    @Binding var selection: FilterType

    // MARK: - Body

    var body: some View {
        Picker("Filter", selection: $selection) {
            ForEach(FilterType.allCases) { filter in
                Text(filter.displayName)
                    .tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }
}

// MARK: - Preview

#Preview {
    FilterTabView(selection: .constant(.all))
        .padding()
        .frame(width: 320)
}
