import Foundation

struct Library: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let collectionType: String?

    func isVideoLibrary() -> Bool {
        guard let collectionType else { return true }
        let videoTypes = ["movies", "tvshows", "mixed", "homevideos"]
        return videoTypes.contains(collectionType.lowercased())
    }
}
