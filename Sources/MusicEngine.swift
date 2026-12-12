import SwiftUI
import MediaPlayer
import Combine

class MusicEngine: ObservableObject {
    @Published var songs: [MPMediaItem] = []
    @Published var playlists: [MPMediaItemCollection] = []
    @Published var albums: [MPMediaItemCollection] = []
    @Published var currentItem: MPMediaItem?
    @Published var isPlaying: Bool = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 1
    @Published var permissionDenied: Bool = false
    @Published var shuffleMode: MPMusicShuffleMode = .off
    @Published var repeatMode: MPMusicRepeatMode = .none
    
    @Published var lyricsText: String = "Tap Lyrics to load lyrics."
    @Published var isLoadingLyrics: Bool = false
    private var lastFetchedSongID: MPMediaEntityPersistentID?
    
    private let player = MPMusicPlayerController.systemMusicPlayer
    private var timer: AnyCancellable?
    
    init() {
        requestAccess()
        setupNotifications()
    }
    
    func requestAccess() {
        MPMediaLibrary.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                if status == .authorized {
                    self?.loadLibrary()
                } else {
                    self?.permissionDenied = true
                }
            }
        }
    }
    
    func loadLibrary() {
        self.songs = MPMediaQuery.songs().items ?? []
        self.playlists = MPMediaQuery.playlists().collections ?? []
        self.albums = MPMediaQuery.albums().collections ?? []
        self.currentItem = player.nowPlayingItem ?? self.songs.first
        self.isPlaying = (player.playbackState == .playing)
        self.shuffleMode = player.shuffleMode
        self.repeatMode = player.repeatMode
    }
    
    func setupNotifications() {
        player.beginGeneratingPlaybackNotifications()
        NotificationCenter.default.addObserver(forName: .MPMusicPlayerControllerNowPlayingItemDidChange, object: player, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            self.currentItem = self.player.nowPlayingItem
            self.duration = max(self.player.nowPlayingItem?.playbackDuration ?? 1, 1)
            self.fetchLyricsIfNeeded(force: true)
        }
        NotificationCenter.default.addObserver(forName: .MPMusicPlayerControllerPlaybackStateDidChange, object: player, queue: .main) { [weak self] _ in
            self?.isPlaying = (self?.player.playbackState == .playing)
        }
        timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self = self else { return }
            self.currentTime = self.player.currentPlaybackTime
            if let item = self.player.nowPlayingItem, item.persistentID != self.currentItem?.persistentID {
                self.currentItem = item
                self.duration = max(item.playbackDuration, 1)
                self.fetchLyricsIfNeeded(force: true)
            }
        }
    }
    
    func play(song: MPMediaItem, in collectionItems: [MPMediaItem]? = nil) {
        let queueItems = collectionItems ?? songs
        let collection = MPMediaItemCollection(items: queueItems)
        player.setQueue(with: collection)
        player.nowPlayingItem = song
        player.play()
        currentItem = song
        isPlaying = true
        fetchLyricsIfNeeded(force: true)
    }
    
    func playCollection(_ collection: MPMediaItemCollection) {
        guard let first = collection.items.first else { return }
        play(song: first, in: collection.items)
    }
    
    func togglePlayPause() {
        if isPlaying { player.pause() } else { player.play() }
        isPlaying.toggle()
    }
    
    func nextTrack() { player.skipToNextItem() }
    func prevTrack() { player.skipToPreviousItem() }
    func seek(to time: TimeInterval) { player.currentPlaybackTime = time }
    
    func toggleShuffle() {
        shuffleMode = (shuffleMode == .off) ? .songs : .off
        player.shuffleMode = shuffleMode
    }
    
    func cycleRepeat() {
        switch repeatMode {
        case .none, .default: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .none
        @unknown default: repeatMode = .none
        }
        player.repeatMode = repeatMode
    }
    
    func fetchLyricsIfNeeded(force: Bool = false) {
        guard let item = currentItem else {
            lyricsText = "No song currently playing."
            return
        }
        if !force && lastFetchedSongID == item.persistentID { return }
        lastFetchedSongID = item.persistentID
        
        if let embedded = item.lyrics, !embedded.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            self.lyricsText = embedded
            return
        }
        
        let title = item.title ?? ""
        let artist = item.artist ?? ""
        guard !title.isEmpty else {
            self.lyricsText = "No lyrics available for this track."
            return
        }
        
        isLoadingLyrics = true
        lyricsText = "Searching for lyrics..."
        
        var components = URLComponents(string: "https://lrclib.net")!
        components.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist)
        ]
        
        guard let url = components.url else {
            isLoadingLyrics = false
            lyricsText = "Could not load lyrics."
            return
        }
        
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            DispatchQueue.main.async {
                self?.isLoadingLyrics = false
                guard let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    self?.lyricsText = "No lyrics found for " + title
                    return
                }
                if let plain = json["plainLyrics"] as? String, !plain.isEmpty {
                    self?.lyricsText = plain
                } else if let synced = json["syncedLyrics"] as? String, !synced.isEmpty {
                    let lines = synced.components(separatedBy: "\n").map { line -> String in
                        if let closeBracket = line.firstIndex(of: "]") {
                            return String(line[line.index(after: closeBracket)...]).trimmingCharacters(in: .whitespaces)
                        }
                        return line
                    }
                    self?.lyricsText = lines.joined(separator: "\n")
                } else {
                    self?.lyricsText = "No lyrics found for " + title
                }
            }
        }.resume()
    }
}
