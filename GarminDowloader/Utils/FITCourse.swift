import Foundation
import FITSwiftSDK

/// Builds a FIT course file from the GPS track of a recorded FIT activity.
enum FITCourse {
    struct NoTrack: LocalizedError {
        var errorDescription: String? { "No GPS track to make a course from" }
    }

    private struct Point {
        let time: DateTime
        let lat: Int32
        let lon: Int32
        let altitude: Double?
        let recordedDistance: Double?
    }

    static func make(fromActivity data: Data, name: String) throws -> Data {
        // The decoder holds its listener weakly; this constant keeps it alive.
        let listener = FitListener()
        let decoder = Decoder(stream: FITSwiftSDK.InputStream(data: data))
        decoder.addMesgListener(listener)
        try decoder.read()
        let messages = listener.fitMessages

        let points: [Point] = messages.recordMesgs.compactMap { record in
            guard let time = record.getTimestamp(),
                  let lat = record.getPositionLat(),
                  let lon = record.getPositionLong()
            else { return nil }
            return Point(time: time, lat: lat, lon: lon,
                         altitude: record.getEnhancedAltitude() ?? record.getAltitude(),
                         recordedDistance: record.getDistance())
        }
        guard let first = points.first, let last = points.last, points.count > 1 else {
            throw NoTrack()
        }

        // Distance from the start: the device's own figure, else measured between points.
        var distances: [Double] = [0]
        for (previous, point) in zip(points, points.dropFirst()) {
            let total = distances[distances.count - 1]
            if let recorded = point.recordedDistance, let origin = first.recordedDistance {
                distances.append(max(total, recorded - origin))
            } else {
                distances.append(total + metres(previous, point))
            }
        }

        let session = messages.sessionMesgs.first
        let sport = session?.getSport() ?? .generic
        let duration = max(0, Double(last.time.timestamp) - Double(first.time.timestamp))

        let fileID = FileIdMesg()
        try fileID.setType(.course)
        try fileID.setManufacturer(.development)
        try fileID.setProduct(0)
        try fileID.setSerialNumber(1)
        try fileID.setTimeCreated(first.time)

        let course = CourseMesg()
        try course.setName(String(name.prefix(40)))
        try course.setSport(sport)

        let lap = LapMesg()
        try lap.setTimestamp(first.time)
        try lap.setStartTime(first.time)
        try lap.setTotalElapsedTime(duration)
        try lap.setTotalTimerTime(duration)
        try lap.setTotalDistance(distances[distances.count - 1])
        try lap.setStartPositionLat(first.lat)
        try lap.setStartPositionLong(first.lon)
        try lap.setEndPositionLat(last.lat)
        try lap.setEndPositionLong(last.lon)
        if let ascent = session?.getTotalAscent() {
            try lap.setTotalAscent(ascent)
        }

        let start = EventMesg()
        try start.setTimestamp(first.time)
        try start.setEvent(.timer)
        try start.setEventType(.start)

        let encoder = Encoder()
        encoder.write(mesgs: [fileID, course, lap, start])

        for (point, distance) in zip(points, distances) {
            let record = RecordMesg()
            try record.setTimestamp(point.time)
            try record.setPositionLat(point.lat)
            try record.setPositionLong(point.lon)
            try record.setDistance(distance)
            if let altitude = point.altitude {
                try record.setAltitude(altitude)
            }
            encoder.write(mesg: record)
        }

        let stop = EventMesg()
        try stop.setTimestamp(last.time)
        try stop.setEvent(.timer)
        try stop.setEventType(.stopDisableAll)
        encoder.write(mesg: stop)

        return encoder.close()
    }

    /// Great-circle distance between two points.
    private static func metres(_ a: Point, _ b: Point) -> Double {
        let radians = Double.pi / 2_147_483_648.0  // semicircles to radians
        let lat1 = Double(a.lat) * radians, lat2 = Double(b.lat) * radians
        let dLat = lat2 - lat1
        let dLon = (Double(b.lon) - Double(a.lon)) * radians
        let h = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * 6_371_000 * asin(min(1, h.squareRoot()))
    }
}
