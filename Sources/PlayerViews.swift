import SwiftUI
import MediaPlayer

struct FullNowPlayingView: View {
    @ObservedObject var engine: MusicEngine
    @Environment(\.dismiss) var dismiss
    @State private var showLyrics = false

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.08).ignoresSafeArea()
            if let img = engine.currentTrack?.artwork {
                Image(uiImage: img).resizable().scaledToFill().blur(radius: 80).opacity(0.45).ignoresSafeArea()
            }
            VStack(spacing: 18) {
                Capsule().fill(Color.white.opacity(0.35)).frame(width: 40, height: 5).padding(.top, 10)
                if let track = engine.currentTrack {
                    if showLyrics {
                        ScrollViewReader { proxy in
                            ScrollView(showsIndicators: false) {
                                LazyVStack(alignment: .leading, spacing: 16) {
                                    if engine.isLoadingLyrics {
                                        Text("Loading timed lyrics...").foregroundColor(.white.opacity(0.7))
                                    } else if engine.syncedLyrics.isEmpty {
                                        Text("No timed lyrics available").foregroundColor(.white.opacity(0.7))
                                    } else {
                                        ForEach(Array(engine.syncedLyrics.enumerated()), id: \.element.id) { idx, line in
                                            Text(line.text)
                                                .font(.system(size: engine.activeLyricIndex == idx ? 23 : 19, weight: .bold, design: .rounded))
                                                .foregroundColor(engine.activeLyricIndex == idx ? .white : .white.opacity(0.35))
                                                .id(idx)
                                                .onTapGesture { engine.seek(to: line.time) }
                                        }
                                    }
                                }.padding(20)
                            }
                            .onChange(of: engine.activeLyricIndex) { target in
                                if let t = target { withAnimation { proxy.scrollTo(t, anchor: .center) } }
                            }
                        }
                        .background(.ultraThinMaterial).cornerRadius(24)
                    } else {
                        Spacer()
                        ArtView(img: track.artwork, size: 260, radius: 24)
                        Spacer()
                        VStack(alignment: .leading, spacing: 4) {
                            Text(track.title).font(.title2.bold()).foregroundColor(.white).lineLimit(1)
                            Text(track.artist).font(.body).foregroundColor(.white.opacity(0.7)).lineLimit(1)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Slider(value: Binding(get: { engine.currentTime }, set: { engine.seek(to: $0) }), in: 0...max(track.duration, 1))
                        .accentColor(.white)

                    HStack(spacing: 32) {
                        Button(action: { engine.toggleShuffle() }) {
                            Image(systemName: "shuffle").foregroundColor(engine.shuffleMode == .songs ? .pink : .white.opacity(0.6))
                        }
                        Button(action: { engine.previousTrack() }) {
                            Image(systemName: "backward.fill").font(.title).foregroundColor(.white)
                        }
                        Button(action: { engine.togglePlayPause() }) {
                            Image(systemName: engine.isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 62)).foregroundColor(.white)
                        }
                        Button(action: { engine.nextTrack() }) {
                            Image(systemName: "forward.fill").font(.title).foregroundColor(.white)
                        }
                        Button(action: { engine.cycleRepeat() }) {
                            Image(systemName: engine.repeatMode == .one ? "repeat.1" : "repeat")
                                .foregroundColor(engine.repeatMode != .none ? .pink : .white.opacity(0.6))
                        }
                    }

                    HStack {
                        Button(action: { withAnimation { showLyrics.toggle() } }) {
                            Label(showLyrics ? "Artwork" : "Timed Lyrics", systemImage: "quote.bubble.fill")
                                .font(.subheadline.bold()).padding(.horizontal, 16).padding(.vertical, 9)
                                .background(showLyrics ? Color.white : Color.white.opacity(0.16))
                                .foregroundColor(showLyrics ? .black : .white).clipShape(Capsule())
                        }
                        Spacer()
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.down").foregroundColor(.white).padding(10).background(.ultraThinMaterial).clipShape(Circle())
                        }
                    }.padding(.bottom, 14)
                }
            }.padding(.horizontal, 24)
        }
    }
}

struct ArtView: View {
    let img: UIImage?
    let size: CGFloat
    let radius: CGFloat
    var body: some View {
        Group {
            if let image = img {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [.pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").font(.system(size: size * 0.35, weight: .bold)).foregroundColor(.white)
                }
            }
        }.frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
