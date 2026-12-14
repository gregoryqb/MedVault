import Foundation
import SwiftData

/// Stored form of a `MedicalRecord`. Only the ID is in plaintext; every health field is inside
/// `payload`, an AES-GCM sealed box (H-TS-03, H-PHI-02). Never leaves the Repository layer.
@Model
final class PersistedRecord {
    @Attribute(.unique) var id: UUID
    var payload: Data

    init(id: UUID, payload: Data) {
        self.id = id
        self.payload = payload
    }
}
