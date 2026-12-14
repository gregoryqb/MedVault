import SwiftUI

struct RecordRow: View {
    let record: MedicalRecord

    var body: some View {
        HStack(spacing: AppSpacing.m) {
            RecordTypeBadge(type: record.type)
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(record.title)
                    .font(AppFont.headline)
                    .foregroundStyle(AppColor.primaryText)
                    .lineLimit(2)
                    .accessibilityIdentifier("records.row.title")
                Text(subtitle)
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppColor.secondaryText)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, AppSpacing.xs)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        var parts = [record.type.displayName, record.date.formatted(date: .abbreviated, time: .omitted)]
        if !record.provider.isEmpty { parts.append(record.provider) }
        return parts.joined(separator: " · ")
    }
}
