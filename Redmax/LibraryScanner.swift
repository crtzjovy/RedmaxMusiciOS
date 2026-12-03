import Foundation
import MediaPlayer
import SwiftData
import Observation

@MainActor @Observable final class LibraryScanner {
    var status = "Not scanned yet"
    var denied = false
    var scanning = false
    private var observing = false

    func start(_ ctx: ModelContext) {
        MPMediaLibrary.requestAuthorization { [weak self] auth in
            Task { @MainActor in
                guard let self else { return }
                if auth == .authorized {
                    self.denied = false
                    self.scan(ctx)
                    self.watch(ctx)
                } else {
                    self.denied = true
                    self.status = "Allow Media & Apple Music access in Settings > Redmax."
                }
            }
        }
    }

    /// Re-scan automatically whenever the iPhone music library changes.
    private func watch(_ ctx: ModelContext) {
        guard !observing else { return }
        observing = true
        MPMediaLibrary.default().beginGeneratingLibraryChangeNotifications()
        NotificationCenter.default.addObserver(forName: .MPMediaLibraryDidChange, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.scan(ctx) }
        }
    }

    func scan(_ ctx: ModelContext) {
        guard MPMediaLibrary.authorizationStatus() == .authorized, !scanning else { return }
        scanning = true; defer { scanning = false }
        let items = MPMediaQuery.songs().items ?? []
        var known = Dictionary(uniqueKeysWithValues:
            ((try? ctx.fetch(FetchDescriptor<Track>())) ?? []).map { ($0.pid, $0) })
        var seen = Set<String>()
        var added = 0, protectedCount = 0

        for it in items {
            // DRM-protected Apple Music downloads and cloud-only songs have no playable file.
            if it.assetURL == nil || it.isCloudItem { protectedCount += 1; continue }
            let pid = String(it.persistentID)
            seen.insert(pid)
            if known[pid] != nil { continue }
            let t = Track(pid: pid,
                          title: it.title ?? "Unknown title",
                          artist: it.artist ?? "Unknown artist",
                          album: it.albumTitle ?? "",
                          genre: it.genre ?? "",
                          duration: it.playbackDuration)
            t.playCount = it.playCount
            if let d = it.dateAdded as Date? { t.addedOn = d }
            ctx.insert(t); known[pid] = t; added += 1
        }
        // Remove songs that were deleted from the phone.
        var removed = 0
        for (pid, t) in known where !seen.contains(pid) { ctx.delete(t); removed += 1 }
        try? ctx.save()

        status = "\(seen.count) songs in library" + (added > 0 ? " · \(added) new" : "")
            + (removed > 0 ? " · \(removed) removed" : "")
            + (protectedCount > 0 ? " · \(protectedCount) skipped (protected/cloud)" : "")
    }
}
