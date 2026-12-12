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
