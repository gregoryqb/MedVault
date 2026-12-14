import SwiftUI

struct RecordEditorView: View {
    @State var viewModel: RecordEditorViewModel
    @FocusState private var focusedField: Field?

    private enum Field { case title, provider, notes }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $viewModel.type) {
                        ForEach(RecordType.allCases) { type in
                            Label(type.displayName, systemImage: type.symbolName).tag(type)
                        }
                    }
                    .accessibilityIdentifier("editor.type")
                    TextField("Title (required)", text: $viewModel.title)
                        .focused($focusedField, equals: .title)
                        .textInputAutocapitalization(.sentences)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .provider }
                        .accessibilityIdentifier("editor.title")
                    DatePicker("Date", selection: $viewModel.date, displayedComponents: .date)
                        .accessibilityIdentifier("editor.date")
                    TextField("Provider or clinic", text: $viewModel.provider)
                        .focused($focusedField, equals: .provider)
                        .textContentType(.organizationName)
                        .accessibilityIdentifier("editor.provider")
                }
                Section("Notes") {
                    TextField("Results, dosage, reactions…", text: $viewModel.notes, axis: .vertical)
                        .focused($focusedField, equals: .notes)
                        .lineLimit(4...12)
                        .accessibilityIdentifier("editor.notes")
                }
                if let message = viewModel.errorMessage {
                    Section {
                        Text(message)
                            .foregroundStyle(AppColor.destructive)
                            .font(AppFont.footnote)
                            .accessibilityIdentifier("editor.error")
                    }
                }
            }
            .navigationTitle(viewModel.isNew ? "New Record" : "Edit Record")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(viewModel.hasChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { viewModel.cancel() }
                        .accessibilityIdentifier("editor.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await viewModel.save() } }
                        .disabled(!viewModel.canSave)
                        .accessibilityIdentifier("editor.save")
                }
            }
            .onAppear { if viewModel.isNew { focusedField = .title } }
        }
    }
}
