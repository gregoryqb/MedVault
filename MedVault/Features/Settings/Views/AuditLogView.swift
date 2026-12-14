import SwiftUI

struct AuditLogView: View {
    @State var viewModel: AuditLogViewModel

    var body: some View {
        content
            .navigationTitle("Activity Log")
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failure(let message):
            ContentUnavailableView("Activity log unavailable", systemImage: "exclamationmark.triangle", description: Text(message))
        case .success(let events) where events.isEmpty:
            ContentUnavailableView("No activity yet", systemImage: "list.bullet.rectangle")
        case .success(let events):
            List(events) { event in
                HStack(spacing: AppSpacing.m) {
                    Image(systemName: event.action.isSecurityEvent ? "exclamationmark.shield.fill" : "checkmark.shield")
                        .foregroundStyle(event.action.isSecurityEvent ? .orange : AppColor.secondaryText)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text(title(for: event))
                            .font(AppFont.body)
                        Text(event.timestamp.formatted(date: .abbreviated, time: .standard))
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.secondaryText)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("auditLog.row")
            }
            .accessibilityIdentifier("auditLog.list")
        }
    }

    private func title(for event: AuditEvent) -> String {
        if let count = event.count, event.action == .exported {
            return "\(event.action.displayName) (\(count))"
        }
        return event.action.displayName
    }
}
