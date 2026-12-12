import SwiftUI
import MediaPlayer

struct CollectionWrapper: Identifiable {
    let id = UUID()
    let collection: MPMediaItemCollection
    let title: String
}

struct ContentView: View {
    @StateObject private var engine = MusicEngine()
    @State private var selectedTab = 0
    @State private var showFullPlayer = false
    @State private var searchText = ""
    @State private var activeCollection: CollectionWrapper?
    
    var filteredSongs: [MPMediaItem] {
        if searchText.isEmpty { return engine.songs }
        return engine.songs.filter {
            ($0.title ?? "").localizedCaseInsensitiveContains(searchText) ||
            ($0.artist ?? "").localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var artworkImage: UIImage? {
        engine.currentItem?.artwork?.image(at: CGSize(width: 400, height: 400))
    }
    
    var headerTitle: String {
        switch selectedTab {
        case 0: return "Songs"
        case 1: return "Playlists"
        case 2: return "Albums"
        default: return "Search"
        }
    }
    
    var body: some View {
        ZStack {
            if let img = artworkImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .blur(radius: 75)
                    .overlay(Color.black.opacity(0.65).ignoresSafeArea())
            } else {
                LinearGradient(colors: [Color(red: 0.06, green: 0.1, blue: 0.2), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
            }
            
            VStack(spacing: 0) {
                HStack {
                    Text(headerTitle)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
                
                if selectedTab == 3 {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundColor(.white.opacity(0.6))
                        TextField("Songs, Artists...", text: $searchText)
                            .foregroundColor(.white)
                    }
                    .padding(10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.2), lineWidth: 0.8))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }
                
                if engine.permissionDenied {
                    Spacer()
                    Text("Enable Media & Apple Music access in Settings")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.white.opacity(0.7))
                        .padding()
                    Spacer()
                } else {
                    ScrollView {
                        if selectedTab == 0 || selectedTab == 3 {
                            songListView(songs: filteredSongs)
                        } else if selectedTab == 1 {
                            playlistsListView()
                        } else if selectedTab == 2 {
                            albumsGridView()
                        }
                    }
                }
            }
            
            VStack(spacing: 10) {
                Spacer()
                
                Button(action: { showFullPlayer = true }) {
                    HStack(spacing: 12) {
                        if let img = artworkImage {
                            Image(uiImage: img)
                                .resizable()
                                .frame(width: 40, height: 40)
                                .cornerRadius(8)
                        } else {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(.white.opacity(0.15))
                                .frame(width: 40, height: 40)
                                .overlay(Image(systemName: "music.note").foregroundColor(.white))
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(engine.currentItem?.title ?? "Not Playing")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text(engine.currentItem?.artist ?? "Tap a song to play")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                        Spacer()
                        
                        Button(action: { engine.togglePlayPause() }) {
                            Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.white)
                                .padding(8)
                        }
                        Button(action: { engine.nextTrack() }) {
                            Image(systemName: "forward.fill")
                                .font(.system(size: 16))
                                .foregroundColor(.white.opacity(0.85))
                                .padding(6)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
                    .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                }
                .padding(.horizontal, 16)
                
                HStack(spacing: 8) {
                    tabButton(icon: "music.note", label: "Songs", index: 0)
                    tabButton(icon: "music.note.list", label: "Playlists", index: 1)
                    tabButton(icon: "square.stack", label: "Albums", index: 2)
                    tabButton(icon: "magnifyingglass", label: "Search", index: 3)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
                .shadow(color: .black.opacity(0.4), radius: 15, y: 8)
                .padding(.bottom, 8)
            }
        }
        .sheet(isPresented: $showFullPlayer) {
            FullNowPlayingView(engine: engine, artwork: artworkImage)
        }
        .sheet(item: $activeCollection) { wrapper in
            CollectionDetailView(engine: engine, collection: wrapper.collection, title: wrapper.title)
        }
    }
    func songListView(songs: [MPMediaItem]) -> some View {
        LazyVStack(spacing: 10) {
            if songs.isEmpty {
                Text("No songs found")
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.top, 60)
            } else {
                ForEach(songs, id: \.persistentID) { song in
                    Button(action: { engine.play(song: song, in: songs) }) {
                        HStack(spacing: 14) {
                            if let art = song.artwork?.image(at: CGSize(width: 100, height: 100)) {
                                Image(uiImage: art)
                                    .resizable()
                                    .frame(width: 48, height: 48)
                                    .cornerRadius(10)
                            } else {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(.white.opacity(0.12))
                                    .frame(width: 48, height: 48)
                                    .overlay(Image(systemName: "music.note").foregroundColor(.blue))
                            }
                            
                            VStack(alignment: .leading, spacing: 3) {
                                Text(song.title ?? "Unknown Title")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(engine.currentItem?.persistentID == song.persistentID ? .blue : .white)
                                    .lineLimit(1)
                                Text(song.artist ?? "Unknown Artist")
                                    .font(.system(size: 13))
                                    .foregroundColor(.white.opacity(0.65))
                                    .lineLimit(1)
                            }
                            Spacer()
                            if engine.currentItem?.persistentID == song.persistentID && engine.isPlaying {
                                Image(systemName: "waveform")
                                    .foregroundColor(.blue)
                            }
                        }
                        .padding(10)
                        .background(.ultraThinMaterial.opacity(0.55), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 150)
    }
    
    func playlistsListView() -> some View {
        LazyVStack(spacing: 10) {
            if engine.playlists.isEmpty {
                Text("No playlists found")
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.top, 60)
            } else {
                ForEach(engine.playlists, id: \.persistentID) { playlist in
                    let name = playlist.value(forProperty: MPMediaPlaylistPropertyName) as? String ?? "Untitled Playlist"
                    Button(action: {
                        activeCollection = CollectionWrapper(collection: playlist, title: name)
                    }) {
                        HStack(spacing: 14) {
                            if let art = playlist.representativeItem?.artwork?.image(at: CGSize(width: 100, height: 100)) {
                                Image(uiImage: art)
                                    .resizable()
                                    .frame(width: 54, height: 54)
                                    .cornerRadius(12)
                            } else {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.white.opacity(0.12))
                                    .frame(width: 54, height: 54)
                                    .overlay(Image(systemName: "music.note.list").foregroundColor(.blue))
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                Text(String(playlist.count) + " songs")
                                    .font(.system(size: 13))
                                    .foregroundColor(.white.opacity(0.65))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.white.opacity(0.4))
                        }
                        .padding(10)
                        .background(.ultraThinMaterial.opacity(0.55), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 150)
    }
    
    func albumsGridView() -> some View {
        let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
        return LazyVGrid(columns: columns, spacing: 16) {
            ForEach(engine.albums, id: \.persistentID) { album in
                let title = album.representativeItem?.albumTitle ?? "Unknown Album"
                let artist = album.representativeItem?.albumArtist ?? album.representativeItem?.artist ?? "Unknown Artist"
                Button(action: {
                    activeCollection = CollectionWrapper(collection: album, title: title)
                }) {
                    VStack(alignment: .leading, spacing: 6) {
                        if let art = album.representativeItem?.artwork?.image(at: CGSize(width: 240, height: 240)) {
                            Image(uiImage: art)
                                .resizable()
                                .aspectRatio(1, contentMode: .fit)
                                .cornerRadius(14)
                        } else {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(.white.opacity(0.12))
                                .aspectRatio(1, contentMode: .fit)
                                .overlay(Image(systemName: "square.stack").font(.largeTitle).foregroundColor(.blue))
                        }
                        Text(title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(artist)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                    .padding(10)
                    .background(.ultraThinMaterial.opacity(0.5), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 150)
    }
    
    func tabButton(icon: String, label: String, index: Int) -> some View {
        Button(action: { selectedTab = index }) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                if selectedTab == index {
                    Text(label)
                        .font(.system(size: 12, weight: .semibold))
                }
            }
            .foregroundColor(selectedTab == index ? .blue : .white.opacity(0.75))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(selectedTab == index ? Color.blue.opacity(0.22) : Color.clear, in: Capsule())
        }
    }
}
