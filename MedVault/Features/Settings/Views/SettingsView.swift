import SwiftUI

struct SettingsView: View {
    @State var viewModel: SettingsViewModel
    @State private var isConfirmingErase = false

    var body: some View {
        List {
            Section {
                LabeledContent("Auto-lock", value: "After \(viewModel.autoLockMinutes) minutes")
                    .accessibilityIdentifier("settings.autoLock")
                LabeledContent("Also locks", value: "When you leave the app")
                LabeledContent("Storage", value: "This iPhone only")
            } header: {
                Text("Security")
            } footer: {
                Text("Records are encrypted, excluded from backups, and never sent over the network.")
            }
            Section {
                Button { viewModel.openActivityLog() } label: {
                    Label("Activity Log", systemImage: "list.bullet.rectangle")
                }
                .accessibilityIdentifier("settings.activityLog")
                Button { viewModel.openPrivacyNotice() } label: {
                    Label("Privacy Notice", systemImage: "hand.raised")
                }
                .accessibilityIdentifier("settings.privacyNotice")
            }
            Section {
                Button(role: .destructive) {
                    isConfirmingErase = true
                } label: {
                    HStack {
                        Label("Erase All Data", systemImage: "trash")
                        Spacer()
                        if viewModel.isErasing { ProgressView() }
                    }
                }
                .disabled(viewModel.isErasing)
                .accessibilityIdentifier("settings.erase")
            } footer: {
                Text("Deletes every record, the activity log, and the encryption key from this iPhone.")
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Erase all data?", isPresented: $isConfirmingErase, titleVisibility: .visible) {
            Button("Erase All Data", role: .destructive) {
                Task { await viewModel.eraseAllData() }
            }
            .accessibilityIdentifier("settings.confirmErase")
        } message: {
            Text("All records will be permanently deleted. This can't be undone.")
        }
        .alert("Couldn't erase data", isPresented: errorBinding) {
            Button("OK") { viewModel.clearError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.clearError() } })
    }
}
