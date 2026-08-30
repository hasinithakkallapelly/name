import Foundation

/// Talks to the local Morning Reels backend running on your home network.
/// Base URL is user-configurable in Settings since your machine's LAN IP
/// can change (e.g. "http://192.168.1.23:8787").
final class ReelsAPI {
    static let shared = ReelsAPI()

    private let defaultsKey = "morningReels.baseURL"

    var baseURL: URL {
        get {
            if let stored = UserDefaults.standard.string(forKey: defaultsKey),
               let url = URL(string: stored) {
                return url
            }
            return URL(string: "http://localhost:8787")!
        }
        set {
            UserDefaults.standard.set(newValue.absoluteString, forKey: defaultsKey)
        }
    }

    private let session = URLSession(configuration: .default)
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        return decoder
    }()

    func fetchReels() async throws -> [Reel] {
        let url = baseURL.appendingPathComponent("reels")
        let (data, _) = try await session.data(from: url)
        return try decoder.decode([Reel].self, from: data)
    }

    func addReel(urlString: String) async throws -> Reel {
        var request = URLRequest(url: baseURL.appendingPathComponent("reels"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["url": urlString])
        let (data, _) = try await session.data(for: request)
        return try decoder.decode(Reel.self, from: data)
    }

    func deleteReel(id: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("reels/\(id)"))
        request.httpMethod = "DELETE"
        _ = try await session.data(for: request)
    }

    func retryReel(id: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("reels/\(id)/retry"))
        request.httpMethod = "POST"
        _ = try await session.data(for: request)
    }

    func fetchMorningSets(setCount: Int = 3, setSize: Int = 5) async throws -> [[Reel]] {
        var components = URLComponents(url: baseURL.appendingPathComponent("morning"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "sets", value: "\(setCount)"),
            URLQueryItem(name: "size", value: "\(setSize)"),
        ]
        let (data, _) = try await session.data(from: components.url!)
        return try decoder.decode(MorningSets.self, from: data).sets
    }

    func videoURL(for reel: Reel) -> URL? {
        guard let filename = reel.filename else { return nil }
        return baseURL.appendingPathComponent("media/\(filename)")
    }
}
