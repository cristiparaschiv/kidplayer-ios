import Foundation

struct Playlist: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let itemCount: Int
    let imageUrl: String?
}
