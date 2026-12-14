import Foundation

/// A single medical record entered by the device owner.
///
/// PHI (H-PHI-01): every stored property except `id` is health information and lives only
/// inside the AES-GCM encrypted payload (see `RecordCipher`). Never log, print, or send
/// these values anywhere (H-PR-08).
struct MedicalRecord: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    var type: RecordType
    var title: String
    var date: Date
    var provider: String
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        type: RecordType,
        title: String,
        date: Date,
        provider: String = "",
        notes: String = "",
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.date = date
        self.provider = provider
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Case- and diacritic-insensitive match on the searchable text fields.
    func matches(query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return [title, provider, notes, type.displayName].contains {
            $0.range(of: trimmed, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}
