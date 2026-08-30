import Foundation

struct Reel: Identifiable, Codable, Hashable {
    let id: String
    let url: String
    let source: String
    let title: String?
    let status: String
    let error: String?
    let addedAt: String
    let filename: String?

    enum CodingKeys: String, CodingKey {
        case id, url, source, title, status, error
        case addedAt = "added_at"
        case filename
    }

    var isReady: Bool { status == "ready" }
}

struct MorningSets: Codable {
    let sets: [[Reel]]
}
