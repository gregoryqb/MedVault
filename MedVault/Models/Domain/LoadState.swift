import Foundation

enum LoadState<Value> {
    case idle
    case loading
    case success(Value)
    case failure(String)

    var value: Value? {
        if case .success(let value) = self { return value }
        return nil
    }
}

extension LoadState: Equatable where Value: Equatable {}
