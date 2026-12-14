import SwiftUI

struct ExportView: View {
    @State var viewModel: ExportViewModel

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Records", selection: $viewModel.scope) {
                        Text("All records").tag(ExportViewModel.Scope.all)
                        ForEach(RecordType.allCases) { type in
                            Text(type.displayName).tag(ExportViewModel.Scope.type(type))
                        }
                    }
                    .accessibilityIdentifier("export.scope")
                    LabeledContent("Included", value: "\(viewModel.selectedRecords.count)")
                        .accessibilityIdentifier("export.count")
                } footer: {
                    Text("You'll confirm with Face ID or your passcode. Once you share the PDF, the copy is no longer protected by MedVault.")
                }
                if let message = viewModel.errorMessage {
                    Section {
                        Text(message)
                            .foregroundStyle(AppColor.destructive)
                            .font(AppFont.footnote)
                            .accessibilityIdentifier("export.error")
                    }
                }
                Section {
                    Button {
                        Task { await viewModel.export() }
                    } label: {
                        HStack {
                            Label("Export PDF", systemImage: "doc.richtext")
                            Spacer()
                            if viewModel.isExporting { ProgressView() }
                        }
                    }
                    .disabled(!viewModel.canExport)
                    .accessibilityIdentifier("export.button")
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { viewModel.cancel() }
                        .accessibilityIdentifier("export.close")
                }
            }
            .task { await viewModel.load() }
        }
    }
}
