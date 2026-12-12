import SwiftUI
import MediaPlayer

enum PrismTab: String, CaseIterable {
    case library = "Library"
    case search = "Search"
    var icon: String { self == .library ? "music.square.stack.fill" : "magnifyingglass" }
}

enum LibraryPage: String, Identifiable {
    case playlists = "Playlists"
    case albums = "Albums"
    case songs = "Songs"
    var id: String { rawValue }
}

extension Color {
    static let appleMusicRed = Color(red: 0.98, green: 0.18, blue: 0.28)
}

struct ContentView: View {
    @StateObject private var engine = MusicEngine()
    @State private var tab: PrismTab = .library
    @State private var query = ""
    @State private var showPlayer = false
    @State private var selectedGroup: MediaGroup?
    @State private var activePage: LibraryPage?

    var filtered: Array<TrackItem> {
        query.isEmpty ? engine.allTracks : engine.allTracks.filter {
            $0.title.localizedCaseInsensitiveContains(query) || $0.artist.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(red: 0.04, green: 0.04, blue: 0.06).ignoresSafeArea()
            if let img = engine.currentTrack?.artwork {
                GeometryReader { g in
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height)
                        .blur(radius: 85).opacity(0.26).clipped()
                }.ignoresSafeArea()
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(tab.rawValue).font(.system(size: 34, weight: .bold)).foregroundColor(.white)
                    Spacer()
                    Button(action: { engine.loadLibrary() }) {
                        Image(systemName: "arrow.clockwise").font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.appleMusicRed).padding(9).background(.ultraThinMaterial).clipShape(Circle())
                    }
                }.padding(.top, 10)

                if !engine.isAuthorized {
                    VStack(spacing: 14) {
                        Image(systemName: "music.note").font(.system(size: 42)).foregroundColor(.appleMusicRed)
                        Text("Allow Apple Music Access").font(.headline).foregroundColor(.white)
                        Button("Connect Library") { engine.requestAuthorization() }
                            .font(.subheadline.bold()).padding(.horizontal, 22).padding(.vertical, 10)
                            .background(Color.appleMusicRed).foregroundColor(.white).clipShape(Capsule())
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if tab == .library {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            VStack(spacing: 0) {
                                LibMenuRow(icon: "music.note.list", title: "Playlists", count: engine.playlists.count) { activePage = .playlists }
                                Divider().background(Color.white.opacity(0.14)).padding(.leading, 40)
                                LibMenuRow(icon: "square.stack.fill", title: "Albums", count: engine.albums.count) { activePage = .albums }
                                Divider().background(Color.white.opacity(0.14)).padding(.leading, 40)
                                LibMenuRow(icon: "music.note", title: "Songs", count: engine.allTracks.count) { activePage = .songs }
                            }

                            if !engine.albums.isEmpty {
                                Text("Recently Added").font(.system(size: 22, weight: .bold)).foregroundColor(.white)
                                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 18) {
                                    ForEach(engine.albums) { al in
                                        VStack(alignment: .leading, spacing: 5) {
                                            ArtView(img: al.artwork, size: 162, radius: 10)
                                            Text(al.title).font(.system(size: 14, weight: .medium)).foregroundColor(.white).lineLimit(1)
                                            Text(al.subtitle).font(.system(size: 13)).foregroundColor(.white.opacity(0.55)).lineLimit(1)
                                        }.onTapGesture { selectedGroup = al }
                                    }
                                }
                            }
                        }.padding(.bottom, 150)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundColor(.white.opacity(0.55))
                        TextField("Artists, Songs, Lyrics, and More", text: $query).foregroundColor(.white)
                    }.padding(11).background(Color.white.opacity(0.1)).cornerRadius(12)

                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            ForEach(filtered) { track in
                                AppleMusicTrackRow(track: track, isCurrent: engine.currentTrack?.id == track.id)
                                    .onTapGesture { engine.play(track: track); showPlayer = true }
                                Divider().background(Color.white.opacity(0.12)).padding(.leading, 62)
                            }
                        }.padding(.bottom, 150)
                    }
                }
            }.padding(.horizontal, 16)

            VStack(spacing: 10) {
                if let track = engine.currentTrack {
                    HStack(spacing: 12) {
                        ArtView(img: track.artwork, size: 42, radius: 8)
                        Text(track.title).font(.system(size: 14, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                        Spacer()
                        Button(action: { engine.togglePlayPause() }) {
                            Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 18, weight: .bold)).foregroundColor(.white).padding(6)
                        }
                        Button(action: { engine.nextTrack() }) {
                            Image(systemName: "forward.fill").font(.system(size: 16, weight: .bold)).foregroundColor(.white).padding(6)
                        }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7).background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.28), lineWidth: 0.8))
                    .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
                    .onTapGesture { showPlayer = true }
                }

                HStack(spacing: 8) {
                    ForEach(PrismTab.allCases, id: \.self) { item in
                        Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { tab = item } }) {
                            HStack(spacing: 6) {
                                Image(systemName: item.icon).font(.system(size: 16, weight: .semibold))
                                Text(item.rawValue).font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundColor(tab == item ? .appleMusicRed : .white.opacity(0.65))
                            .padding(.vertical, 10).padding(.horizontal, 20)
                            .background(tab == item ? Color.white.opacity(0.16) : Color.clear).clipShape(Capsule())
                        }
                    }
                }
                .padding(5).background(.ultraThinMaterial).clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.28), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
            }.padding(.horizontal, 14).padding(.bottom, 8)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showPlayer) { FullNowPlayingView(engine: engine) }
        .sheet(item: $selectedGroup) { grp in GroupDetailSheet(group: grp, engine: engine, showPlayer: $showPlayer) }
        .sheet(item: $activePage) { page in LibraryCategorySheet(page: page, engine: engine, selectedGroup: $selectedGroup, showPlayer: $showPlayer) }
    }
}
