import Foundation

/// Application result type matching the Android app's Result sealed class.
/// Named AppResult to avoid conflict with Swift's built-in Result type.
enum AppResult<T> {
    case success(T)
    case error(String?)
    case loading

    var data: T? {
        if case .success(let data) = self { return data }
        return nil
    }

    var message: String? {
        if case .error(let message) = self { return message }
        return nil
    }

    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }
}

struct PaginatedResult<T> {
    let items: [T]
    let totalCount: Int
    let startIndex: Int
    let hasMore: Bool
}
