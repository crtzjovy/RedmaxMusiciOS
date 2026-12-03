import Foundation
import AVFoundation
import MediaPlayer
import Observation

@MainActor @Observable final class Player {
    var queue: [Track] = []
    var index = 0
    var current: Track?
    var isPlaying = false
    var progress = 0.0
    var duration = 0.0
    var shuffle = false
    var repeatMode = 0   // 0 off, 1 all, 2 one
    var onPlayed: ((Track) -> Void)?

    private let av = AVPlayer()

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        av.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600), queue: .main) { [weak self] t in
            Task { @MainActor in self?.progress = t.seconds.isFinite ? t.seconds : 0 }
        }
        NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.ended() }
        }
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in Task { @MainActor in self?.toggle() }; return .success }
        c.pauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.toggle() }; return .success }
        c.nextTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.next() }; return .success }
        c.previousTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.previous() }; return .success }
    }

    private func url(for pid: String) -> URL? {
        guard let id = UInt64(pid) else { return nil }
        let q = MPMediaQuery.songs()
        q.addFilterPredicate(MPMediaPropertyPredicate(value: id, forProperty: MPMediaItemPropertyPersistentID))
        return q.items?.first?.assetURL
    }

    func play(_ tracks: [Track], at i: Int) {
        guard tracks.indices.contains(i) else { return }
        queue = tracks; index = i; load()
    }

    private func load() {
        guard queue.indices.contains(index) else { return }
        let t = queue[index]
        guard let u = url(for: t.pid) else { next(); return }
        current = t; duration = t.duration; progress = 0
        av.replaceCurrentItem(with: AVPlayerItem(url: u))
        av.play(); isPlaying = true
        onPlayed?(t)
        updateInfo()
    }

    func toggle() {
        if isPlaying { av.pause() } else { av.play() }
        isPlaying.toggle(); updateInfo()
    }

    func next() {
        guard !queue.isEmpty else { return }
        if shuffle { index = Int.random(in: 0..<queue.count) }
        else if index + 1 < queue.count { index += 1 }
        else if repeatMode == 1 { index = 0 }
        else { av.pause(); isPlaying = false; return }
        load()
    }

    func previous() {
        if progress > 3 { seek(0); return }
        if index > 0 { index -= 1 } else if repeatMode == 1 { index = queue.count - 1 }
        load()
    }

    func seek(_ s: Double) {
        av.seek(to: CMTime(seconds: s, preferredTimescale: 600)); progress = s
    }

    private func ended() {
        if repeatMode == 2 { seek(0); av.play() } else { next() }
    }

    private func updateInfo() {
        guard let t = current else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: t.title,
            MPMediaItemPropertyArtist: t.artist,
            MPMediaItemPropertyAlbumTitle: t.album,
            MPMediaItemPropertyPlaybackDuration: t.duration,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
    }
}
