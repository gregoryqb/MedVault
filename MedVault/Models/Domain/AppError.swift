import Foundation

/// The single error surface ViewModels handle. Repositories and security services translate
/// CryptoKit, Keychain, SwiftData, and LocalAuthentication failures into these cases.
enum AppError: Error, Equatable {
    case persistence
    case encryption
    case integrityCheckFailed
    case keyUnavailable
    case authenticationFailed
    case authenticationCancelled
    case passcodeNotSet
    case validation(String)
    case export
    case unknown

    var userMessage: String {
        switch self {
        case .persistence:
            String(localized: "Your records couldn't be saved or loaded. Please try again.")
        case .encryption, .keyUnavailable:
            String(localized: "MedVault couldn't unlock its secure storage. Lock and unlock the app, then try again.")
        case .integrityCheckFailed:
            String(localized: "A record failed its integrity check and can't be shown.")
        case .authenticationFailed:
            String(localized: "Authentication failed.")
        case .authenticationCancelled:
            String(localized: "Authentication was cancelled.")
        case .passcodeNotSet:
            String(localized: "Set a passcode for this iPhone in Settings to use MedVault.")
        case .validation(let message):
            message
        case .export:
            String(localized: "The PDF couldn't be created. Please try again.")
        case .unknown:
            String(localized: "Something went wrong. Please try again.")
        }
    }
}
