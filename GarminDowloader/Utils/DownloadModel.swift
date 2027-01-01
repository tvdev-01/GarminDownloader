import SwiftUI
import Combine

enum SaveKind: String, CaseIterable, Identifiable {
    case activity, course

    var id: String { rawValue }

    var title: String {
        switch self {
        case .activity: return "Activity"
        case .course: return "Course"
        }
    }

    var explanation: String {
        switch self {
        case .activity:
            return "The original file recorded by your device, with speed, heart rate and all other data."
        case .course:
            return "A FIT course built from each activity's GPS track, ready to import into Garmin Connect or copy to a device. Activities without GPS can't be saved this way."
        }
    }
}

enum CheckState {
    case none, some, all
}

@MainActor
final class DownloadModel: ObservableObject {
    @Published var filters = FilterSettings.load() {
        didSet {
            guard filters != oldValue else { return }
            filters.save()
            results = []
            selection = []
            searched = false
        }
    }
    @Published private(set) var hasKey: Bool
    @Published var keyRejected = false
    @Published var folder = FolderStore.load()
    @Published var results: [GarminActivity] = []
    @Published var selection: Set<Int> = []
    @Published var searched = false
    @Published var status = ""
    @Published var statusIsError = false
    @Published var progress: Double?
    @Published var problems: [String] = []
    @Published var isBusy = false

    private var apiKey: String
    private var task: Task<Void, Never>?
    private let pageSize = 40  // Garmin fails on large pages.

    init() {
        let stored = KeychainStore.load()
        apiKey = stored
        hasKey = !stored.isEmpty
    }

    /// The stored key, for the dialog that edits it. It is never shown anywhere else.
    var keyForEditing: String { apiKey }

    /// Uses the key from now on. Returns false when it could not be written to the
    /// Keychain; it is still used until the app quits.
    func setKey(_ newKey: String) -> Bool {
        let key = newKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return false }
        apiKey = key
        hasKey = true
        keyRejected = false
        return KeychainStore.save(key)
    }

    var selectionState: CheckState {
        if selection.isEmpty { return .none }
        return selection.count >= results.count ? .all : .some
    }

    func toggleAll() {
        if selectionState == .all {
            selection = []
        } else {
            selection = Set(results.map { $0.activityId })
        }
    }

    func toggle(_ id: Int) {
        if selection.contains(id) {
            selection.remove(id)
        } else {
            selection.insert(id)
        }
    }

    func cancel() { task?.cancel() }

    func chooseFolder(_ result: Result<URL, any Error>) {
        do {
            let url = try result.get()
            try FolderStore.save(url)
            folder = FolderStore.load() ?? url
        } catch {
            status = "Could not use that folder: \(error.localizedDescription)"
            statusIsError = true
        }
    }

    private func makeClient() throws -> GarminAPI {
        guard hasKey else {
            throw Limits.Invalid(message: "Enter your Personal API key first")
        }
        return GarminAPI(key: apiKey)
    }

    private func run(_ work: @escaping @MainActor () async throws -> Void) {
        guard !isBusy else { return }
        isBusy = true
        statusIsError = false
        problems = []
        progress = nil
        task = Task {
            do {
                try await work()
            } catch {
                if Task.isCancelled || error is CancellationError {
                    status = "Cancelled"
                } else {
                    status = error.localizedDescription
                    statusIsError = true
                    if let garmin = error as? GarminError, case .badKey = garmin {
                        keyRejected = true
                    }
                }
            }
            progress = nil
            isBusy = false
        }
    }

    func search() {
        run { [self] in
            let limits = try Limits(filters)
            let client = try makeClient()
            var query: [String: String] = [:]
            query["activityType"] = filters.activityType
            query["activitySubType"] = filters.activitySubtype
            query["minDistance"] = limits.minDistance.map { String(Int($0.rounded(.down))) }
            query["maxDistance"] = limits.maxDistance.map { String(Int($0.rounded(.up))) }
            query["minElevation"] = limits.minAscent.map { String(Int($0.rounded(.down))) }
            query["maxElevation"] = limits.maxAscent.map { String(Int($0.rounded(.up))) }
            query["startDate"] = limits.startDay
            query["endDate"] = limits.endDay
            results = []
            selection = []
            searched = false
            var offset = 0
            while true {
                try Task.checkCancellation()
                status = "Searching… \(results.count) found"
                let page = try await client.activities(start: offset, limit: pageSize,
                                                       query: query)
                try Task.checkCancellation()
                // Check again locally so the result is exact whatever the server does.
                let matches = page.filter {
                    limits.allows(distance: $0.distance, ascent: $0.elevationGain, day: $0.localDay)
                }
                results += matches
                selection.formUnion(matches.map { $0.activityId })
                if page.count < pageSize { break }
                offset += page.count
            }
            searched = true
            status = results.count == 1 ? "1 matching activity"
                                        : "\(results.count) matching activities"
        }
    }

    func download(as kind: SaveKind) {
        run { [self] in
            guard let folder else {
                throw Limits.Invalid(message: "Choose a destination folder first")
            }
            let client = try makeClient()
            let chosen = results.filter { selection.contains($0.activityId) }

            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() } }

            var written = 0
            var skipped = 0
            progress = 0
            for (number, activity) in chosen.enumerated() {
                try Task.checkCancellation()
                status = "Saving \(number + 1) of \(chosen.count)…"
                progress = Double(number) / Double(chosen.count)

                let stem = Self.fileStem(activity)
                let courseURL = folder.appendingPathComponent("\(stem)_course.fit")
                switch kind {
                case .course:
                    if activity.hasPolyline == false {
                        problems.append("\(stem): no GPS track to make a course from")
                        continue
                    }
                    if Self.exists(courseURL) {
                        skipped += 1
                        continue
                    }
                case .activity:
                    let haveActivity = ["fit", "gpx", "tcx"].contains {
                        Self.exists(folder.appendingPathComponent("\(stem).\($0)"))
                    }
                    if haveActivity {
                        skipped += 1
                        continue
                    }
                }

                do {
                    let archive = try await client.download(activityID: activity.activityId)
                    let file = try Zip.activityFile(in: archive)
                    switch kind {
                    case .activity:
                        let url = folder.appendingPathComponent("\(stem).\(file.fileExtension)")
                        try file.content.write(to: url, options: .atomic)
                    case .course:
                        guard file.fileExtension == "fit" else { throw FITCourse.NoTrack() }
                        let data = try FITCourse.make(fromActivity: file.content,
                                                      name: activity.activityName ?? stem)
                        try data.write(to: courseURL, options: .atomic)
                    }
                    written += 1
                } catch GarminError.badKey {
                    throw GarminError.badKey  // Every later request would fail too.
                } catch GarminError.rateLimited {
                    throw GarminError.rateLimited
                } catch {
                    try Task.checkCancellation()
                    problems.append("\(stem): \(error.localizedDescription)")
                }
            }

            var parts = ["Saved \(written) \(written == 1 ? "file" : "files")"]
            if skipped > 0 { parts.append("\(skipped) already there") }
            if !problems.isEmpty {
                parts.append("\(problems.count) \(problems.count == 1 ? "problem" : "problems")")
            }
            status = parts.joined(separator: " · ")
        }
    }

    private static func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    /// For example "2026-12-01_0930_Morning Ride_123456789".
    private static func fileStem(_ activity: GarminActivity) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HHmm"
        let date = activity.startDate.map { formatter.string(from: $0) } ?? "undated"
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " -_"))
        let name = String(String.UnicodeScalarView(
            (activity.activityName ?? "activity").unicodeScalars.filter { allowed.contains($0) }))
        return "\(date)_\(name.prefix(50))_\(activity.activityId)"
    }
}
