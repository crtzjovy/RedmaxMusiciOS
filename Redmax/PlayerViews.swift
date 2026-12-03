import SwiftUI

struct MiniPlayer: View {
    @Environment(Player.self) private var player
    @State private var open = false

    var body: some View {
        if let t = player.current {
            Button { open = true } label: {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 6).fill(Theme.red.opacity(0.8)).frame(width: 40, height: 40)
                        .overlay(Image(systemName: "music.note").foregroundStyle(.white))
                    VStack(alignment: .leading) {
                        Text(t.title).lineLimit(1).font(.subheadline.bold())
                        Text(t.artist).lineLimit(1).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { player.toggle() } label: { Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title3) }
                    Button { player.next() } label: { Image(systemName: "forward.fill").font(.title3) }
                }
                .padding(10).background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 12)).padding(.horizontal, 8)
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $open) { NowPlayingView() }
        }
    }
}

struct NowPlayingView: View {
    @Environment(Player.self) private var player
    @State private var dragging = false
    @State private var value = 0.0

    var body: some View {
        @Bindable var p = player
        VStack(spacing: 22) {
            Spacer()
            RoundedRectangle(cornerRadius: 20).fill(Theme.red.opacity(0.85)).frame(width: 280, height: 280)
                .overlay(Image(systemName: "music.note").font(.system(size: 90)).foregroundStyle(.white))
            VStack(spacing: 4) {
                Text(player.current?.title ?? "").font(.title2.bold()).multilineTextAlignment(.center)
                Text(player.current?.artist ?? "").foregroundStyle(.secondary)
            }
            VStack {
                Slider(value: Binding(get: { dragging ? value : player.progress },
                                      set: { value = $0 }),
                       in: 0...max(player.duration, 1)) { editing in
                    dragging = editing
                    if !editing { player.seek(value) }
                }
                HStack { Text(fmt(player.progress)); Spacer(); Text(fmt(player.duration)) }
                    .font(.caption).foregroundStyle(.secondary)
            }
            HStack(spacing: 34) {
                Button { player.shuffle.toggle() } label: {
                    Image(systemName: "shuffle").foregroundStyle(player.shuffle ? Theme.red : .secondary)
                }
                Button { player.previous() } label: { Image(systemName: "backward.fill").font(.title) }
                Button { player.toggle() } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 64))
                }
                Button { player.next() } label: { Image(systemName: "forward.fill").font(.title) }
                Button { player.repeatMode = (player.repeatMode + 1) % 3 } label: {
                    Image(systemName: player.repeatMode == 2 ? "repeat.1" : "repeat")
                        .foregroundStyle(player.repeatMode == 0 ? .secondary : Theme.red)
                }
            }
            .foregroundStyle(.primary).font(.title3)
            Spacer()
        }
        .padding(28)
        .presentationDragIndicator(.visible)
    }
}
