import SwiftUI

struct LockView: View {
    @State var viewModel: LockViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: AppSpacing.xl) {
            Spacer()
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 72))
                .foregroundStyle(AppColor.accent)
                .accessibilityHidden(true)
            VStack(spacing: AppSpacing.s) {
                Text("MedVault")
                    .font(AppFont.largeTitle)
                Text("Your medical records are encrypted and stay on this iPhone.")
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppColor.secondaryText)
                    .multilineTextAlignment(.center)
            }
            message
            Spacer()
            actionButton
        }
        .padding(AppSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.background)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.refreshPasscodeState() }
        }
    }

    @ViewBuilder
    private var message: some View {
        switch viewModel.state {
        case .passcodeRequired:
            Label("Set a passcode for this iPhone in Settings › Face ID & Passcode to protect your records.",
                  systemImage: "exclamationmark.triangle.fill")
                .font(AppFont.footnote)
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("lock.passcodeRequired")
        case .failed(let text):
            Text(text)
                .font(AppFont.footnote)
                .foregroundStyle(AppColor.destructive)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("lock.error")
        case .idle, .authenticating:
            EmptyView()
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        if viewModel.state == .passcodeRequired {
            Button {
                viewModel.refreshPasscodeState()
            } label: {
                Text("I've set a passcode").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("lock.recheckButton")
        } else {
            Button {
                Task { await viewModel.unlock() }
            } label: {
                Label("Unlock", systemImage: "faceid").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.state == .authenticating)
            .accessibilityIdentifier("lock.unlockButton")
        }
    }
}
