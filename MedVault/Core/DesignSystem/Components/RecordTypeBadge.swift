import SwiftUI

/// Rounded SF Symbol tile tinted with the record type's color.
struct RecordTypeBadge: View {
    let type: RecordType
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: type.symbolName)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(AppColor.recordType(type).gradient, in: RoundedRectangle(cornerRadius: size * 0.28))
            .accessibilityHidden(true)
    }
}
