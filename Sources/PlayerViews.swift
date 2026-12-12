import SwiftUI
import MediaPlayer

struct FullNowPlayingView: View {
    @ObservedObject var engine: MusicEngine
    @Environment(\.dismiss) var dismiss
    @State private var showLyrics = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(red: 0.06, green: 0.06, blue: 0.08).ignoresSafeArea()
                if let img = engine.currentTrack?.artwork {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .blur(radius: 75).opacity(0.5).clipped().ignoresSafeArea()
                }
                LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.65)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()

                VStack(spacing: 16) {
                    Capsule().fill(Color.white.opacity(0.35)).frame(width: 38, height: 5).padding(.top, 10)
                    if let track = engine.currentTrack {
                        if showLyrics {
                            HStack(spacing: 12) {
                                ArtView(img: track.artwork, size: 52, radius: 10)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title).font(.headline).foregroundColor(.white).lineLimit(1)
                                    Text(track.artist).font(.subheadline).foregroundColor(.white.opacity(0.7)).lineLimit(1)
                                }
                                Spacer()
                            }
                            ScrollViewReader { proxy in
                                ScrollView(showsIndicators: false) {
                                    LazyVStack(alignment: .leading, spacing: 18) {
                                        if engine.isLoadingLyrics {
                                            Text("Loading timed lyrics...").foregroundColor(.white.opacity(0.7))
                                        } else if engine.syncedLyrics.isEmpty {
                                            Text("No timed lyrics available").foregroundColor(.white.opacity(0.7))
                                        } else {
                                            ForEach(Array(engine.syncedLyrics.enumerated()), id: \.element.id) { idx, line in
                                                Text(line.text)
                                                    .font(.system(size: engine.activeLyricIndex == idx ? 23 : 19, weight: .bold))
                                                    .foregroundColor(engine.activeLyricIndex == idx ? .white : .white.opacity(0.35))
                                                    .id(idx)
                                                    .onTapGesture { engine.seek(to: line.time) }
                                            }
                                        }
                                    }.padding(.vertical, 16).padding(.horizontal, 4)
                                }
                                .onChange(of: engine.activeLyricIndex) { target in
                                    if let t = target { withAnimation { proxy.scrollTo(t, anchor: .center) } }
                                }
                            }.frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            Spacer()
                            ArtView(img: track.artwork, size: min(geo.size.width - 56, 275), radius: 16)
                                .scaleEffect(engine.isPlaying ? 1.0 : 0.88)
                                .animation(.spring(response: 0.45, dampingFraction: 0.75), value: engine.isPlaying)
                                .shadow(color: .black.opacity(0.45), radius: 22, y: 12)
                            Spacer()
                            VStack(alignment: .leading, spacing: 3) {
                                Text(track.title).font(.system(size: 21, weight: .bold)).foregroundColor(.white).lineLimit(1)
                                Text(track.artist).font(.system(size: 16)).foregroundColor(.white.opacity(0.7)).lineLimit(1)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }

                        VStack(spacing: 4) {
                            Slider(value: Binding(get: { engine.currentTime }, set: { engine.seek(to: $0) }), in: 0...max(track.duration, 1)).accentColor(.white)
                            HStack {
                                Text(fmt(engine.currentTime))
                                Spacer()
                                Text("-" + fmt(max(0, track.duration - engine.currentTime)))
                            }.font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundColor(.white.opacity(0.6))
                        }

                        HStack(spacing: 30) {
                            Button(action: { engine.toggleShuffle() }) {
                                Image(systemName: "shuffle").foregroundColor(engine.shuffleMode == .songs ? .appleMusicRed : .white.opacity(0.6))
                            }
                            Button(action: { engine.previousTrack() }) {
                                Image(systemName: "backward.fill").font(.system(size: 28)).foregroundColor(.white)
                            }
                            Button(action: { engine.togglePlayPause() }) {
                                Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 42)).foregroundColor(.white)
                            }
                            Button(action: { engine.nextTrack() }) {
                                Image(systemName: "forward.fill").font(.system(size: 28)).foregroundColor(.white)
                            }
                            Button(action: { engine.cycleRepeat() }) {
                                Image(systemName: engine.repeatMode == .one ? "repeat.1" : "repeat")
                                    .foregroundColor(engine.repeatMode != .none ? .appleMusicRed : .white.opacity(0.6))
                            }
                        }.padding(.vertical, 6)

                        HStack {
                            Button(action: { withAnimation { showLyrics.toggle() } }) {
                                Image(systemName: "quote.bubble.fill").font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(showLyrics ? .black : .white).padding(10)
                                    .background(showLyrics ? Color.white : Color.white.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            Spacer()
                            Button(action: { dismiss() }) {
                                Image(systemName: "chevron.down").foregroundColor(.white).padding(10).background(.ultraThinMaterial).clipShape(Circle())
                            }
                        }.padding(.bottom, 14)
                    }
                }.padding(.horizontal, 24).frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }

    private func fmt(_ sec: TimeInterval) -> String { String(format: "%d:%02d", Int(sec) / 60, Int(sec) % 60) }
}
