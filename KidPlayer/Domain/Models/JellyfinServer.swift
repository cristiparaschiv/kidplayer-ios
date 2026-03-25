import Foundation

struct JellyfinServer: Equatable {
    let url: String
    let username: String
    let userId: String
    let authToken: String

    /// Base URL with trailing slash stripped
    var baseUrl: String {
        url.hasSuffix("/") ? String(url.dropLast()) : url
    }
}
