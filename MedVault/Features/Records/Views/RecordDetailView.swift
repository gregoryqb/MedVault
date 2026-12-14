import SwiftUI

struct RecordDetailView: View {
    @State var viewModel: RecordDetailViewModel
    @State private var isConfirmingDelete = false

    var body: some View {
        content
            .navigationTitle("Record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit") { viewModel.edit() }
                        .disabled(viewModel.state.value == nil)
                        .accessibilityIdentifier("detail.edit")
                }
            }
            .task { await viewModel.load() }
            .confirmationDialog("Delete this record?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                Button("Delete Record", role: .destructive) { Task { await viewModel.delete() } }
                    .accessibilityIdentifier("detail.confirmDelete")
            } message: {
                Text("This can't be undone.")
            }
            .alert("Couldn't delete the record", isPresented: actionErrorBinding) {
                Button("OK") { viewModel.clearActionError() }
            } message: {
                Text(viewModel.actionError ?? "")
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failure(let message):
            ContentUnavailableView {
                Label("Record unavailable", systemImage: "exclamationmark.shield")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { Task { await viewModel.load() } }
            }
        case .success(let record):
            details(record)
        }
    }

    private func details(_ record: MedicalRecord) -> some View {
        List {
            Section {
                HStack(spacing: AppSpacing.m) {
                    RecordTypeBadge(type: record.type, size: 48)
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text(record.title)
                            .font(AppFont.title)
                            .accessibilityIdentifier("detail.title")
                        Text(record.type.displayName)
                            .font(AppFont.subheadline)
                            .foregroundStyle(AppColor.secondaryText)
                    }
                }
                .padding(.vertical, AppSpacing.xs)
            }
            Section("Details") {
                LabeledContent("Date", value: record.date.formatted(date: .long, time: .omitted))
                if !record.provider.isEmpty {
                    LabeledContent("Provider", value: record.provider)
                        .accessibilityIdentifier("detail.provider")
                }
            }
            if !record.notes.isEmpty {
                Section("Notes") {
                    Text(record.notes)
                        .font(AppFont.body)
                        .accessibilityIdentifier("detail.notes")
                    Button {
                        viewModel.copyNotes()
                    } label: {
                        Label("Copy Notes", systemImage: "doc.on.doc")
                    }
                }
            }
            Section {
                LabeledContent("Last updated", value: record.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(AppFont.footnote)
            }
            Section {
                Button("Delete Record", role: .destructive) { isConfirmingDelete = true }
                    .accessibilityIdentifier("detail.delete")
            }
        }
    }

    private var actionErrorBinding: Binding<Bool> {
        Binding(get: { viewModel.actionError != nil }, set: { if !$0 { viewModel.clearActionError() } })
    }
}
