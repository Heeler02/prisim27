import SwiftUI
import MediaPlayer

struct LibMenuRow: View {
    let icon: String
    let title: String
    let count: Int
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 20)).foregroundColor(.appleMusicRed).frame(width: 26)
                Text(title).font(.system(size: 20)).foregroundColor(.white)
                Spacer()
                Text("\(count)").font(.system(size: 15)).foregroundColor(.white.opacity(0.45))
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.white.opacity(0.35))
            }.padding(.vertical, 12)
        }
    }
}

struct LibraryCategorySheet: View {
    let page: LibraryPage
    @ObservedObject var engine: MusicEngine
    @Binding var selectedGroup: MediaGroup?
    @Binding var showPlayer: Bool
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.07).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(page.rawValue).font(.system(size: 30, weight: .bold)).foregroundColor(.white)
                    Spacer()
                    Button("Done") { dismiss() }.font(.headline).foregroundColor(.appleMusicRed)
                }.padding(.top, 16)

                ScrollView(showsIndicators: false) {
                    if page == .playlists {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            ForEach(engine.playlists) { pl in
                                GroupCardView(group: pl).onTapGesture { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { selectedGroup = pl } }
                            }
                        }
                    } else if page == .albums {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            ForEach(engine.albums) { al in
                                GroupCardView(group: al).onTapGesture { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { selectedGroup = al } }
                            }
                        }
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(engine.allTracks) { track in
                                AppleMusicTrackRow(track: track, isCurrent: engine.currentTrack?.id == track.id)
                                    .onTapGesture { engine.play(track: track); dismiss(); showPlayer = true }
                                Divider().background(Color.white.opacity(0.12)).padding(.leading, 62)
                            }
                        }
                    }
                }
            }.padding(.horizontal, 16)
        }
    }
}

struct AppleMusicTrackRow: View {
    let track: TrackItem
    let isCurrent: Bool
    var body: some View {
        HStack(spacing: 12) {
            ArtView(img: track.artwork, size: 50, radius: 8)
            VStack(alignment: .leading, spacing: 3) {
                Text(track.title).font(.system(size: 16)).foregroundColor(isCurrent ? .appleMusicRed : .white).lineLimit(1)
                Text(track.artist).font(.system(size: 13)).foregroundColor(.white.opacity(0.58)).lineLimit(1)
            }
            Spacer()
            if isCurrent {
                Image(systemName: "waveform").font(.system(size: 13, weight: .bold)).foregroundColor(.appleMusicRed)
            }
        }.padding(.vertical, 8).contentShape(Rectangle())
    }
}

struct GroupCardView: View {
    let group: MediaGroup
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ArtView(img: group.artwork, size: 150, radius: 12)
            Text(group.title).font(.system(size: 14, weight: .medium)).foregroundColor(.white).lineLimit(1)
            Text(group.subtitle).font(.system(size: 12)).foregroundColor(.white.opacity(0.58)).lineLimit(1)
        }.frame(width: 150)
    }
}

struct GroupDetailSheet: View {
    let group: MediaGroup
    @ObservedObject var engine: MusicEngine
    @Binding var showPlayer: Bool
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.07).ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    Capsule().fill(Color.white.opacity(0.35)).frame(width: 38, height: 5).padding(.top, 10)
                    ArtView(img: group.artwork, size: 190, radius: 14)
                    Text(group.title).font(.title2.bold()).foregroundColor(.white).multilineTextAlignment(.center)
                    Text(group.subtitle).font(.subheadline).foregroundColor(.white.opacity(0.65))
                    HStack(spacing: 12) {
                        Button(action: {
                            if let f = group.tracks.first { engine.play(track: f); dismiss(); showPlayer = true }
                        }) {
                            Label("Play", systemImage: "play.fill").font(.subheadline.bold())
                                .frame(maxWidth: .infinity).padding(.vertical, 11)
                                .background(Color.white.opacity(0.14)).foregroundColor(.appleMusicRed).cornerRadius(12)
                        }
                        Button(action: {
                            if let f = group.tracks.first { engine.toggleShuffle(); engine.play(track: f); dismiss(); showPlayer = true }
                        }) {
                            Label("Shuffle", systemImage: "shuffle").font(.subheadline.bold())
                                .frame(maxWidth: .infinity).padding(.vertical, 11)
                                .background(Color.white.opacity(0.14)).foregroundColor(.appleMusicRed).cornerRadius(12)
                        }
                    }
                    LazyVStack(spacing: 0) {
                        ForEach(group.tracks) { track in
                            AppleMusicTrackRow(track: track, isCurrent: engine.currentTrack?.id == track.id)
                                .onTapGesture { engine.play(track: track); dismiss(); showPlayer = true }
                            Divider().background(Color.white.opacity(0.12)).padding(.leading, 62)
                        }
                    }
                }.padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
    }
}

struct ArtView: View {
    let img: UIImage?
    let size: CGFloat
    let radius: CGFloat
    var body: some View {
        Group {
            if let image = img { Image(uiImage: image).resizable().scaledToFill() }
            else {
                ZStack {
                    LinearGradient(colors: [.appleMusicRed, Color(red: 0.65, green: 0.1, blue: 0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").font(.system(size: size * 0.36, weight: .bold)).foregroundColor(.white)
                }
            }
        }.frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
