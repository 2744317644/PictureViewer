import Foundation

/// One decodable image discovered inside the folder the user opened.
struct ImageItem: Identifiable, Hashable, Sendable {
    let url: URL
    let name: String
    let relativePath: String

    var id: URL { url }
}
