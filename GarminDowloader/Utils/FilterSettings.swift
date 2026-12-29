import Foundation

/// The filter options, saved to UserDefaults whenever they change.
/// Numbers are kept as typed, so an empty box means "no limit".
struct FilterSettings: Codable, Equatable {
    /// "" = all, "cycling" = a parent type, "cycling/road_biking" = a subtype.
    var type = ""
    var minKm = ""
    var maxKm = ""
    var minAscent = ""
    var maxAscent = ""

    private static let key = "filterSettings.v1"

    static func load() -> FilterSettings {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode(FilterSettings.self, from: data)
        else { return FilterSettings() }
        return saved
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    var activityType: String? {
        type.split(separator: "/").first.map { String($0) }
    }

    var activitySubtype: String? {
        let parts = type.split(separator: "/")
        return parts.count == 2 ? String(parts[1]) : nil
    }

    static let types: [(tag: String, label: String)] = [
        ("", "All activities"),
        ("cycling", "Cycling (all)"),
        ("cycling/road_biking", "Cycling · Road"),
        ("cycling/gravel_cycling", "Cycling · Gravel"),
        ("cycling/mountain_biking", "Cycling · Mountain"),
        ("cycling/virtual_ride", "Cycling · Virtual"),
        ("cycling/indoor_cycling", "Cycling · Indoor"),
        ("running", "Running (all)"),
        ("running/trail_running", "Running · Trail"),
        ("running/treadmill_running", "Running · Treadmill"),
        ("hiking", "Hiking"),
        ("walking", "Walking"),
        ("swimming", "Swimming (all)"),
        ("swimming/lap_swimming", "Swimming · Pool"),
        ("swimming/open_water_swimming", "Swimming · Open water"),
        ("fitness_equipment", "Gym equipment"),
        ("multi_sport", "Multisport"),
        ("other", "Other"),
    ]
}

/// Parsed limits. Distances are in metres, as Garmin reports them.
struct Limits {
    var minDistance: Double?
    var maxDistance: Double?
    var minAscent: Double?
    var maxAscent: Double?

    struct Invalid: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    init(_ settings: FilterSettings) throws {
        func number(_ text: String, _ name: String) throws -> Double? {
            let cleaned = text.trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: ",", with: ".")
            if cleaned.isEmpty { return nil }
            guard let value = Double(cleaned), value >= 0, value <= 1_000_000 else {
                throw Invalid(message: "\(name) is not a valid number")
            }
            return value
        }
        minDistance = try number(settings.minKm, "Min distance").map { $0 * 1000 }
        maxDistance = try number(settings.maxKm, "Max distance").map { $0 * 1000 }
        minAscent = try number(settings.minAscent, "Min ascent")
        maxAscent = try number(settings.maxAscent, "Max ascent")

        if let low = minDistance, let high = maxDistance, low > high {
            throw Invalid(message: "Min distance is greater than max distance")
        }
        if let low = minAscent, let high = maxAscent, low > high {
            throw Invalid(message: "Min ascent is greater than max ascent")
        }
    }

    /// An activity with no recorded value fails any limit set on that value.
    func allows(distance: Double?, ascent: Double?) -> Bool {
        func within(_ value: Double?, _ low: Double?, _ high: Double?) -> Bool {
            if low == nil && high == nil { return true }
            guard let value else { return false }
            if let low, value < low { return false }
            if let high, value > high { return false }
            return true
        }
        return within(distance, minDistance, maxDistance) && within(ascent, minAscent, maxAscent)
    }
}
