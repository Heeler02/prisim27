import Foundation
import MediaPlayer
import SwiftUI
import Combine

struct TrackItem: Identifiable, Hashable {
    let id: UInt64
    let title: String
    let artist: String
    let albumTitle: String
    let duration: TimeInterval
    let artwork: UIImage?
    let persistentID: MPMediaEntityPersistentID
}

struct LyricLine: Identifiable, Equatable {
    let id = UUID()
    let time: TimeInterval
    let text: String
}

class MusicEngine: ObservableObject {
    @Published var isAuthorized = false
    @Published var allTracks = Array<TrackItem>()
    @Published var currentTrack: TrackItem?
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var shuffleMode: MPMusicShuffleMode = .off
    @Published var repeatMode: MPMusicRepeatMode = .none
    @Published var syncedLyrics = Array<LyricLine>()
    @Published var isLoadingLyrics = false
    @Published var activeLyricIndex: Int? = nil

    private let player = MPMusicPlayerController.applicationMusicPlayer
    private var timer: AnyCancellable?
    private var lastFetchedID: UInt64?

    init() {
        requestAuthorization()
        timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self = self, self.player.playbackState == .playing else { return }
            self.currentTime = self.player.currentPlaybackTime
            self.updateLyric()
        }
    }

    func requestAuthorization() {
        MPMediaLibrary.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                self?.isAuthorized = (status == .authorized)
                if status == .authorized { self?.loadLibrary() }
            }
        }
    }

    func loadLibrary() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let items = MPMediaQuery.songs().items ?? Array<MPMediaItem>()
            let tracks = items.map {
                TrackItem(
                    id: $0.persistentID,
                    title: $0.title ?? "Unknown",
                    artist: $0.artist ?? "Unknown Artist",
                    albumTitle: $0.albumTitle ?? "",
                    duration: $0.playbackDuration,
                    artwork: $0.artwork?.image(at: CGSize(width: 500, height: 500)),
                    persistentID: $0.persistentID
                )
            }
            DispatchQueue.main.async {
                self?.allTracks = tracks
                if let now = self?.player.nowPlayingItem {
                    self?.currentTrack = tracks.first(where: { $0.id == now.persistentID })
                }
            }
        }
    }

    func play(track: TrackItem) {
        let allItems = MPMediaQuery.songs().items ?? Array<MPMediaItem>()
        player.setQueue(with: MPMediaItemCollection(items: allItems))
        if let match = allItems.first(where: { $0.persistentID == track.persistentID }) {
            player.nowPlayingItem = match
        }
        player.play()
        currentTrack = track
        isPlaying = true
        fetchLyrics(for: track)
    }

    func togglePlayPause() {
        if player.playbackState == .playing { player.pause(); isPlaying = false }
        else { player.play(); isPlaying = true }
    }

    func nextTrack() { player.skipToNextItem(); syncItem() }
    func previousTrack() {
        if player.currentPlaybackTime > 3 { player.currentPlaybackTime = 0 }
        else { player.skipToPreviousItem(); syncItem() }
    }

    func seek(to time: TimeInterval) {
        player.currentPlaybackTime = time
        currentTime = time
        updateLyric()
    }

    func toggleShuffle() {
        shuffleMode = (shuffleMode == .off) ? .songs : .off
        player.shuffleMode = shuffleMode
    }

    func cycleRepeat() {
        repeatMode = (repeatMode == .none) ? .all : (repeatMode == .all ? .one : .none)
        player.repeatMode = repeatMode
    }

    private func syncItem() {
        isPlaying = (player.playbackState == .playing)
        if let item = player.nowPlayingItem, let found = allTracks.first(where: { $0.id == item.persistentID }) {
            currentTrack = found
            if lastFetchedID != found.id { fetchLyrics(for: found) }
        }
    }

    private func updateLyric() {
        var idxMatch: Int? = nil
        for (i, line) in syncedLyrics.enumerated() {
            if currentTime >= line.time { idxMatch = i } else { break }
        }
        if activeLyricIndex != idxMatch { activeLyricIndex = idxMatch }
    }

    func fetchLyrics(for track: TrackItem) {
        lastFetchedID = track.id
        isLoadingLyrics = true
        syncedLyrics = Array<LyricLine>()
        activeLyricIndex = nil
        var comp = URLComponents(string: "https://lrclib.net")
        comp?.queryItems = [
            URLQueryItem(name: "track_name", value: track.title),
            URLQueryItem(name: "artist_name", value: track.artist),
            URLQueryItem(name: "duration", value: String(Int(track.duration)))
        ]
        guard let url = comp?.url else { isLoadingLyrics = false; return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            DispatchQueue.main.async {
                guard let self = self, self.lastFetchedID == track.id else { return }
                self.isLoadingLyrics = false
                guard let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? Dictionary<String, Any>,
                      let lrc = json["syncedLyrics"] as? String else { return }
                self.syncedLyrics = self.parseLRC(lrc)
            }
        }.resume()
    }

    private func parseLRC(_ lrc: String) -> Array<LyricLine> {
        var out = Array<LyricLine>()
        for raw in lrc.components(separatedBy: .newlines) {
            guard raw.hasPrefix("["), let close = raw.firstIndex(of: "]") else { continue }
            let stamp = String(raw[raw.index(after: raw.startIndex)..<close])
            let text = String(raw[raw.index(after: close)...]).trimmingCharacters(in: .whitespaces)
            let parts = stamp.split(separator: ":")
            if parts.count == 2, let m = Double(parts[0]), let s = Double(parts[1]), !text.isEmpty {
                out.append(LyricLine(time: m * 60 + s, text: text))
            }
        }
        return out.sorted { $0.time < $1.time }
    }
}
