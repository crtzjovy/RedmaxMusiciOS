import Foundation
import SwiftData

@Model final class AppUser {
    @Attribute(.unique) var username: String
    var fullName: String
    var role: String          // "admin" or "listener"
    var salt: Data
    var hash: Data
    var createdAt: Date
    var lastLogin: Date?
    init(username: String, fullName: String, role: String, salt: Data, hash: Data) {
        self.username = username; self.fullName = fullName; self.role = role
        self.salt = salt; self.hash = hash; self.createdAt = Date()
    }
}

@Model final class Track {
    @Attribute(.unique) var pid: String      // iPhone media-library persistent ID
    var title: String
    var artist: String
    var album: String
    var genre: String
    var duration: Double
    var playCount: Int
    var addedOn: Date
    init(pid: String, title: String, artist: String, album: String, genre: String, duration: Double) {
        self.pid = pid; self.title = title; self.artist = artist; self.album = album
        self.genre = genre; self.duration = duration; self.playCount = 0; self.addedOn = Date()
    }
}

@Model final class Favorite {
    var username: String
    var pid: String
    init(username: String, pid: String) { self.username = username; self.pid = pid }
}

@Model final class Playlist {
    var owner: String
    var name: String
    var pids: [String]
    init(owner: String, name: String) { self.owner = owner; self.name = name; self.pids = [] }
}

@Model final class UsageSession {
    var username: String
    var started: Date
    var ended: Date
    init(username: String) { self.username = username; self.started = Date(); self.ended = Date() }
}

enum Usage {
    /// Minutes spent per day for the last `days` days (oldest first, today last).
    static func minutes(_ sessions: [UsageSession], days: Int) -> [Int] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let first = cal.date(byAdding: .day, value: -(days - 1), to: today)!
        var secs = [Double](repeating: 0, count: days)
        for s in sessions where s.ended > s.started {
            for d in 0..<days {
                let ds = cal.date(byAdding: .day, value: d, to: first)!
                let de = cal.date(byAdding: .day, value: 1, to: ds)!
                let a = max(s.started, ds), b = min(s.ended, de)
                if b > a { secs[d] += b.timeIntervalSince(a) }
            }
        }
        return secs.map { Int(($0 / 60).rounded()) }
    }
    static func total(_ sessions: [UsageSession]) -> Int {
        Int((sessions.reduce(0.0) { $0 + max(0, $1.ended.timeIntervalSince($1.started)) } / 60).rounded())
    }
    static func short(_ m: Int) -> String { m < 60 ? "\(m) min" : "\(m / 60) h \(m % 60) m" }
    static func text(_ m: Int) -> String { m < 60 ? "\(m) min" : "\(m / 60) h \(m % 60) min" }
}

func fmt(_ s: Double) -> String {
    let t = Int(max(0, s)); return String(format: "%d:%02d", t / 60, t % 60)
}
