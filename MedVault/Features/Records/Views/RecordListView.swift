import SwiftUI

struct RecordListView: View {
    @State var viewModel: RecordListViewModel

    var body: some View {
        content
            .navigationTitle("Records")
            .searchable(text: $viewModel.searchText, prompt: "Search records")
            .toolbar { toolbar }
            .task { await viewModel.load() }
            .refreshable { await viewModel.load() }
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
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failure(let message):
            ContentUnavailableView {
                Label("Records unavailable", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { Task { await viewModel.load() } }
            }
        case .success(let records) where records.isEmpty:
            ContentUnavailableView {
                Label("No records yet", systemImage: "folder.badge.plus")
            } description: {
                Text("Add visits, lab results, medications, allergies, and immunizations.")
            } actions: {
                Button("Add Record") { viewModel.addRecord() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("records.emptyAdd")
            }
        case .success:
            list
        }
    }

    private var list: some View {
        List {
            if viewModel.unreadableCount > 0 {
                Label("\(viewModel.unreadableCount) record(s) failed the integrity check and are hidden.",
                      systemImage: "exclamationmark.shield")
                    .font(AppFont.footnote)
                    .foregroundStyle(.orange)
                    .accessibilityIdentifier("records.integrityWarning")
            }
            ForEach(viewModel.visibleRecords) { record in
                Button {
                    viewModel.select(record)
                } label: {
                    RecordRow(record: record)
                }
                .accessibilityIdentifier("records.row")
                .swipeActions {
                    Button(role: .destructive) {
                        Task { await viewModel.delete(record) }
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .accessibilityIdentifier("records.list")
        .overlay {
            if viewModel.visibleRecords.isEmpty && viewModel.isFiltering {
                ContentUnavailableView.search(text: viewModel.searchText)
                    .accessibilityIdentifier("records.noResults")
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button { viewModel.openSettings() } label: {
                Label("Settings", systemImage: "gearshape")
            }
            .accessibilityIdentifier("records.settings")
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Menu {
                Picker("Type", selection: $viewModel.typeFilter) {
                    Text("All types").tag(RecordType?.none)
                    ForEach(RecordType.allCases) { type in
                        Label(type.displayName, systemImage: type.symbolName).tag(RecordType?.some(type))
                    }
                }
            } label: {
                Label("Filter", systemImage: viewModel.typeFilter == nil
                      ? "line.3.horizontal.decrease.circle"
                      : "line.3.horizontal.decrease.circle.fill")
            }
            .accessibilityIdentifier("records.filter")
            Button { viewModel.export() } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            .accessibilityIdentifier("records.export")
            Button { viewModel.addRecord() } label: {
                Label("Add Record", systemImage: "plus")
            }
            .accessibilityIdentifier("records.add")
        }
    }

    private var actionErrorBinding: Binding<Bool> {
        Binding(get: { viewModel.actionError != nil }, set: { if !$0 { viewModel.clearActionError() } })
    }
}
