import SwiftUI

struct PrivacyNoticeView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.l) {
                section("What MedVault stores",
                        "Only the records you enter: type, title, date, provider, and notes. MedVault also keeps an activity log of when records are viewed, changed, or exported. The log never contains record contents.")
                section("Where it's stored",
                        "On this iPhone only. Each record is encrypted with a key kept in this iPhone's Keychain. Records are excluded from iCloud and computer backups, so they can't be restored on another device.")
                section("Who can see it",
                        "Only someone who can unlock this iPhone with Face ID, Touch ID, or its passcode. MedVault locks after 5 minutes of inactivity and whenever you leave the app.")
                section("What leaves this iPhone",
                        "Nothing, unless you export a PDF and share it. MedVault has no account, no server, no analytics, and no advertising.")
                section("Deleting your data",
                        "Settings › Erase All Data deletes every record, the activity log, and the encryption key. Deleting the app also removes its data.")
            }
            .padding(AppSpacing.l)
        }
        .background(AppColor.background)
        .navigationTitle("Privacy Notice")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("privacyNotice.content")
    }

    private func section(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.s) {
            Text(title).font(AppFont.headline)
            Text(body).font(AppFont.body).foregroundStyle(AppColor.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
