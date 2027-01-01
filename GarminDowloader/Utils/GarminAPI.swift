import Foundation

/// One entry from the activity search. Garmin omits fields freely, so only the ID is required.
struct GarminActivity: Decodable, Identifiable {
    struct Kind: Decodable { let typeKey: String? }

    let activityId: Int
    let activityName: String?
    let startTimeGMT: String?
    let startTimeLocal: String?
    let activityType: Kind?
    let distance: Double?       // metres
    let elevationGain: Double?  // metres
    let hasPolyline: Bool?

    var id: Int { activityId }

    /// The local start day, "yyyy-MM-dd".
    var localDay: String? { startTimeLocal.map { String($0.prefix(10)) } }

    var startDate: Date? {
        guard let startTimeGMT else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: startTimeGMT)
    }
}

enum GarminError: LocalizedError {
    case badKey, rateLimited, noFile, http(Int), badResponse

    var errorDescription: String? {
        switch self {
        case .badKey: return "Garmin rejected the API key. It may have expired; create a new one."
        case .rateLimited: return "Garmin is limiting requests. Wait a while and try again."
        case .noFile: return "No file (manually entered activity?)"
        case .http(let code): return "Garmin returned HTTP \(code)"
        case .badResponse: return "Unexpected response from Garmin"
        }
    }
}

/// The three Personal API requests the app needs, following Garmin's official Python client.
@MainActor
final class GarminAPI {
    private let base = "https://personal.connectapi.garmin.com"
    private let key: String
    private let session = URLSession(configuration: .ephemeral)
    private var token: String?

    init(key: String) { self.key = key }

    func activities(start: Int, limit: Int, query: [String: String]) async throws -> [GarminActivity] {
        var items = [URLQueryItem(name: "start", value: String(start)),
                     URLQueryItem(name: "limit", value: String(limit))]
        items += query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        let data = try await get("/activitylist-service/activities/search/activities",
                                 items: items, accept: "application/json")
        if data.isEmpty { return [] }
        return try JSONDecoder().decode([GarminActivity].self, from: data)
    }

    /// The ZIP holding the originally uploaded file.
    func download(activityID: Int) async throws -> Data {
        try await get("/download-service/files/activity/\(activityID)", items: [],
                      accept: "application/zip, application/x-zip-compressed, application/octet-stream")
    }

    private func accessToken() async throws -> String {
        if let token { return token }
        var request = URLRequest(url: URL(
            string: base + "/personalapitoken-service/personal-api/personal-api-key/token")!)
        request.httpMethod = "POST"
        request.setValue("ApiKey \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        // Garmin answers 404 for a key that has been deleted or replaced.
        if [401, 403, 404].contains(status) { throw GarminError.badKey }
        if status == 429 { throw GarminError.rateLimited }
        guard status == 200 else { throw GarminError.http(status) }
        let value = String(decoding: data, as: UTF8.self).trimmingCharacters(
            in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"")))
        guard !value.isEmpty else { throw GarminError.badResponse }
        token = value
        return value
    }

    private func get(_ path: String, items: [URLQueryItem], accept: String,
                     retry: Bool = true) async throws -> Data {
        var components = URLComponents(string: base + path)!
        if !items.isEmpty { components.queryItems = items }
        var request = URLRequest(url: components.url!)
        let bearer = try await accessToken()
        request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        request.setValue(accept, forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode ?? 0 {
        case 200..<300: return data
        case 401 where retry:
            token = nil
            return try await get(path, items: items, accept: accept, retry: false)
        case 401: throw GarminError.badKey
        case 404: throw GarminError.noFile
        case 429: throw GarminError.rateLimited
        case let code: throw GarminError.http(code)
        }
    }
}
