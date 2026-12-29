import Foundation
import Compression

/// Just enough ZIP reading to take the activity file out of Garmin's download.
/// Foundation has no public ZIP API.
enum Zip {
    struct Entry {
        let fileExtension: String
        let content: Data
    }

    static func activityFile(in archive: Data) throws -> Entry {
        let b = [UInt8](archive)
        func u16(_ i: Int) throws -> Int {
            guard i >= 0, i + 2 <= b.count else { throw GarminError.badResponse }
            return Int(b[i]) | Int(b[i + 1]) << 8
        }
        func u32(_ i: Int) throws -> Int {
            try u16(i) | u16(i + 2) << 16
        }

        // The end-of-central-directory record sits at the very end of the archive.
        var end = b.count - 22
        while end >= 0, try u32(end) != 0x0605_4B50 { end -= 1 }
        guard end >= 0 else { throw GarminError.badResponse }

        var found: [Entry] = []
        var at = try u32(end + 16)
        let count = try u16(end + 10)
        for _ in 0..<count {
            guard try u32(at) == 0x0201_4B50 else { throw GarminError.badResponse }
            let method = try u16(at + 10)
            let packed = try u32(at + 20), size = try u32(at + 24)
            let nameLength = try u16(at + 28)
            let local = try u32(at + 42)
            guard at + 46 + nameLength <= b.count else { throw GarminError.badResponse }
            let name = String(decoding: b[(at + 46)..<(at + 46 + nameLength)], as: UTF8.self)
            let extraLength = try u16(at + 30)
            let commentLength = try u16(at + 32)
            at += 46 + nameLength + extraLength + commentLength

            // Only the extension is taken from the name; the app chooses the file name.
            let ext = (name as NSString).pathExtension.lowercased()
            guard ["fit", "gpx", "tcx"].contains(ext) else { continue }

            let localNameLength = try u16(local + 26)
            let localExtraLength = try u16(local + 28)
            let start = local + 30 + localNameLength + localExtraLength
            guard start + packed <= b.count, size > 0, size <= 200_000_000 else {
                throw GarminError.badResponse
            }
            let raw = Array(b[start..<(start + packed)])
            let content: Data
            switch method {
            case 0: content = Data(raw)
            case 8: content = try inflate(raw, size: size)
            default: throw GarminError.badResponse
            }
            found.append(Entry(fileExtension: ext, content: content))
        }
        guard let entry = found.first(where: { $0.fileExtension == "fit" }) ?? found.first
        else { throw GarminError.badResponse }
        return entry
    }

    /// COMPRESSION_ZLIB means raw DEFLATE, which is what ZIP stores.
    private static func inflate(_ input: [UInt8], size: Int) throws -> Data {
        var output = [UInt8](repeating: 0, count: size)
        let written = compression_decode_buffer(&output, size, input, input.count,
                                                nil, COMPRESSION_ZLIB)
        guard written == size else { throw GarminError.badResponse }
        return Data(output)
    }
}
