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

struct MediaGroup: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let artwork: UIImage?
    let tracks: Array<TrackItem>
}

struct LyricLine: Identifiable, Equatable {
    let id = UUID()
    let time: TimeInterval
    let text: String
}

class MusicEngine: ObservableObject {
    @Published var isAuthorized = false
    @Published var allTracks = Array<TrackItem>()
    @Published var playlists = Array<MediaGroup>()
    @Published var albums = Array<MediaGroup>()
    @Published var currentTrack: TrackItem?
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var shuffleMode: MPMusicShuffleMode = .off
    @Published var repeatMode: MPMusicRepeatMode = .none
    @Published var syncedLyrics = Array<LyricLine>()
    @Published var isLoadingLyrics = false
    @Published var activeLyricIndex: Int? = nil

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var timer: AnyCancellable?
    private var lastFetchedKey: String?

    init() {
        requestAuthorization()
        player.beginGeneratingPlaybackNotifications()
        NotificationCenter.default.addObserver(forName: .MPMusicPlayerControllerNowPlayingItemDidChange, object: player, queue: .main) { [weak self] _ in
            self?.syncSystemNowPlaying()
        }
        NotificationCenter.default.addObserver(forName: .MPMusicPlayerControllerPlaybackStateDidChange, object: player, queue: .main) { [weak self] _ in
            self?.syncSystemNowPlaying()
        }
        timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self = self else { return }
            self.syncSystemNowPlaying()
        }
    }

    func syncSystemNowPlaying() {
        isPlaying = (player.playbackState == .playing)
        currentTime = player.currentPlaybackTime
        if let item = player.nowPlayingItem {
            let live = makeTrack(item)
            let key = "\(live.title)_\(live.artist)"
            if currentTrack?.title != live.title || currentTrack?.artist != live.artist {
                currentTrack = live
                if lastFetchedKey != key {
                    fetchLyrics(for: live)
                }
            }
        }
        updateLyric()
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
            let tracks = items.compactMap { self?.makeTrack($0) }

            var pGroups = Array<MediaGroup>()
            for col in (MPMediaQuery.playlists().collections ?? Array<MPMediaItemCollection>()) {
                guard let pl = col as? MPMediaPlaylist else { continue }
                let pTracks = pl.items.compactMap { self?.makeTrack($0) }
                if !pTracks.isEmpty {
                    pGroups.append(MediaGroup(id: "pl_\(pl.persistentID)", title: pl.name ?? "Playlist", subtitle: "\(pTracks.count) Songs", artwork: pTracks.first?.artwork, tracks: pTracks))
                }
            }

            var aGroups = Array<MediaGroup>()
            for col in (MPMediaQuery.albums().collections ?? Array<MPMediaItemCollection>()) {
                guard let rep = col.representativeItem else { continue }
                let aTracks = col.items.compactMap { self?.makeTrack($0) }
                if !aTracks.isEmpty {
                    aGroups.append(MediaGroup(id: "al_\(rep.albumPersistentID)", title: rep.albumTitle ?? "Album", subtitle: rep.artist ?? "", artwork: aTracks.first?.artwork, tracks: aTracks))
                }
            }

            DispatchQueue.main.async {
                self?.allTracks = tracks
                self?.playlists = pGroups
                self?.albums = aGroups
                self?.syncSystemNowPlaying()
            }
        }
    }

    private func makeTrack(_ item: MPMediaItem) -> TrackItem {
        TrackItem(
            id: item.persistentID,
            title: item.title ?? "Unknown",
            artist: item.artist ?? "Unknown Artist",
            albumTitle: item.albumTitle ?? "",
            duration: max(item.playbackDuration, 1),
            artwork: item.artwork?.image(at: CGSize(width: 500, height: 500)),
            persistentID: item.persistentID
        )
    }

    func play(track: TrackItem) {
        let pred = MPMediaPropertyPredicate(value: track.persistentID, forProperty: MPMediaItemPropertyPersistentID)
        if let items = MPMediaQuery(filterPredicates: Set([pred])).items, !items.isEmpty {
            player.setQueue(with: MPMediaItemCollection(items: items))
            player.nowPlayingItem = items.first
            player.play()
        }
        currentTrack = track
        currentTime = 0
        isPlaying = true
        fetchLyrics(for: track)
    }

    func togglePlayPause() {
        if player.playbackState == .playing { player.pause(); isPlaying = false }
        else { player.play(); isPlaying = true }
    }

    func nextTrack() {
        if !allTracks.isEmpty, let cur = currentTrack, let idx = allTracks.firstIndex(of: cur) {
            let nextIdx = shuffleMode == .songs ? Int.random(in: 0..<allTracks.count) : (idx + 1) % allTracks.count
            play(track: allTracks[nextIdx])
        } else {
            player.skipToNextItem()
            syncSystemNowPlaying()
        }
    }

    func previousTrack() {
        if player.currentPlaybackTime > 3 { seek(to: 0); return }
        if !allTracks.isEmpty, let cur = currentTrack, let idx = allTracks.firstIndex(of: cur) {
            play(track: allTracks[(idx - 1 + allTracks.count) % allTracks.count])
        } else {
            player.skipToPreviousItem()
            syncSystemNowPlaying()
        }
    }

    func seek(to time: TimeInterval) { player.currentPlaybackTime = time; currentTime = time; updateLyric() }
    func toggleShuffle() { shuffleMode = (shuffleMode == .off) ? .songs : .off }
    func cycleRepeat() {
        repeatMode = (repeatMode == .none) ? .all : (repeatMode == .all ? .one : .none)
        player.repeatMode = repeatMode
    }

    private func updateLyric() {
        var idxMatch: Int? = nil
        for (i, line) in syncedLyrics.enumerated() {
            if currentTime >= line.time { idxMatch = i } else { break }
        }
        if activeLyricIndex != idxMatch { activeLyricIndex = idxMatch }
    }

    func fetchLyrics(for track: TrackItem) {
        lastFetchedKey = "\(track.title)_\(track.artist)"
        isLoadingLyrics = true
        syncedLyrics = Array<LyricLine>()
        activeLyricIndex = nil
        var clean = track.title
        if let r = clean.range(of: " (feat.", options: .caseInsensitive) { clean = String(clean[..<r.lowerBound]) }
        if let r = clean.range(of: " [", options: .caseInsensitive) { clean = String(clean[..<r.lowerBound]) }
        var comp = URLComponents()
        comp.scheme = "https"; comp.host = "lrclib.net"; comp.path = "/api/search"
        comp.queryItems = [URLQueryItem(name: "q", value: "\(clean) \(track.artist)")]
        guard let url = comp.url else { isLoadingLyrics = false; return }
        var req = URLRequest(url: url)
        req.setValue("Prism27/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            DispatchQueue.main.async {
                guard let self = self, self.lastFetchedKey == "\(track.title)_\(track.artist)" else { return }
                self.isLoadingLyrics = false
                guard let data = data,
                      let list = try? JSONSerialization.jsonObject(with: data) as? Array<Dictionary<String, Any>>,
                      let best = list.first(where: { ($0["syncedLyrics"] as? String)?.isEmpty == false }) ?? list.first else { return }
                if let lrc = best["syncedLyrics"] as? String, !lrc.isEmpty {
                    self.syncedLyrics = self.parseLRC(lrc)
                } else if let plain = best["plainLyrics"] as? String, !plain.isEmpty {
                    self.syncedLyrics = plain.components(separatedBy: .newlines).filter { !$0.isEmpty }.enumerated().map { LyricLine(time: Double($0.offset) * 4.0, text: $0.element) }
                }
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
