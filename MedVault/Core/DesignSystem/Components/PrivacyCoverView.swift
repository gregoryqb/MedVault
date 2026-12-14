import SwiftUI

/// Shown over the app in the app switcher and while the screen is captured (H-PS-02).
struct PrivacyCoverView: View {
    let isCaptured: Bool

    var body: some View {
        VStack(spacing: AppSpacing.l) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 56))
                .foregroundStyle(AppColor.accent)
            Text("MedVault")
                .font(AppFont.title)
            if isCaptured {
                Text("Records are hidden while your screen is being recorded or shared.")
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppColor.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, AppSpacing.xxl)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.background)
        .accessibilityIdentifier("privacy.cover")
    }
}
