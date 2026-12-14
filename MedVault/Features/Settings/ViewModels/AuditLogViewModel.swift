import Foundation
import Observation

@MainActor
@Observable
final class AuditLogViewModel {
    private(set) var state: LoadState<[AuditEvent]> = .idle
    private let repository: AuditRepositoryProtocol

    init(repository: AuditRepositoryProtocol) {
        self.repository = repository
    }

    func load() async {
        state = .loading
        do {
            state = .success(try await repository.recent(limit: 200))
        } catch let error as AppError {
            state = .failure(error.userMessage)
        } catch {
            state = .failure(AppError.unknown.userMessage)
        }
    }
}
