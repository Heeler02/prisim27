import SwiftUI
import MediaPlayer

enum PrismTab: String, CaseIterable {
    case home = "Home"
    case search = "Search"
    var icon: String { self == .home ? "play.house.fill" : "magnifyingglass" }
}

struct ContentView: View {
    @StateObject private var engine = MusicEngine()
    @State private var tab: PrismTab = .home
    @State private var query = ""
    @State private var showPlayer = false

    var filtered: Array<TrackItem> {
        query.isEmpty ? engine.allTracks : engine.allTracks.filter {
            $0.title.localizedCaseInsensitiveContains(query) || $0.artist.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                Color(red: 0.04, green: 0.04, blue: 0.06)
                if let img = engine.currentTrack?.artwork {
                    Image(uiImage: img).resizable().scaledToFill().blur(radius: 75).opacity(0.45).scaleEffect(1.3)
                }
                LinearGradient(colors: [.black.opacity(0.25), .black.opacity(0.8)], startPoint: .top, endPoint: .bottom)
            }.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(tab == .home ? "Prism 27" : "Search")
                        .font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Spacer()
                    Button(action: { engine.loadLibrary() }) {
                        Image(systemName: "arrow.clockwise").foregroundColor(.white).padding(10)
                            .background(.ultraThinMaterial).clipShape(Circle())
                    }
                }.padding(.top, 10)

                if tab == .search {
                    TextField("Search songs or artists...", text: $query)
                        .padding(12).background(.ultraThinMaterial).cornerRadius(16).foregroundColor(.white)
                }

                if !engine.isAuthorized {
                    VStack(spacing: 12) {
                        Text("Connect Apple Music Library").font(.headline).foregroundColor(.white)
                        Button("Grant Access") { engine.requestAuthorization() }
                            .padding(.horizontal, 20).padding(.vertical, 10).background(Color.pink).foregroundColor(.white).clipShape(Capsule())
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 10) {
                            ForEach(filtered) { track in
                                HStack(spacing: 12) {
                                    ArtView(img: track.artwork, size: 48, radius: 10)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(track.title).font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(engine.currentTrack?.id == track.id ? .pink : .white).lineLimit(1)
                                        Text(track.artist).font(.system(size: 13)).foregroundColor(.white.opacity(0.65)).lineLimit(1)
                                    }
                                    Spacer()
                                }
                                .padding(10).background(.ultraThinMaterial).cornerRadius(16)
                                .onTapGesture { engine.play(track: track); showPlayer = true }
                            }
                        }.padding(.bottom, 150)
                    }
                }
            }.padding(.horizontal, 18)

            VStack(spacing: 10) {
                if let track = engine.currentTrack {
                    HStack(spacing: 12) {
                        ArtView(img: track.artwork, size: 44, radius: 10)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(track.title).font(.system(size: 14, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                            Text(track.artist).font(.system(size: 12)).foregroundColor(.white.opacity(0.7)).lineLimit(1)
                        }
                        Spacer()
                        Button(action: { engine.togglePlayPause() }) {
                            Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill").font(.title3).foregroundColor(.white).padding(8)
                        }
                        Button(action: { engine.nextTrack() }) {
                            Image(systemName: "forward.fill").font(.body).foregroundColor(.white).padding(8)
                        }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(.ultraThinMaterial).cornerRadius(22)
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.3), lineWidth: 1))
                    .onTapGesture { showPlayer = true }
                }

                HStack(spacing: 8) {
                    ForEach(PrismTab.allCases, id: \.self) { item in
                        Button(action: { withAnimation { tab = item } }) {
                            HStack(spacing: 6) {
                                Image(systemName: item.icon)
                                if tab == item { Text(item.rawValue).font(.system(size: 13, weight: .semibold)) }
                            }
                            .foregroundColor(tab == item ? .white : .white.opacity(0.6))
                            .padding(.vertical, 10).padding(.horizontal, 16)
                            .background(tab == item ? Color.white.opacity(0.2) : Color.clear).clipShape(Capsule())
                        }
                    }
                }
                .padding(6).background(.ultraThinMaterial).clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1))
            }.padding(.horizontal, 16).padding(.bottom, 10)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showPlayer) { FullNowPlayingView(engine: engine) }
    }
}
