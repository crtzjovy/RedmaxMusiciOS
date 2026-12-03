import SwiftUI
import SwiftData

struct MainView: View {
    var body: some View {
        TabView {
            LibraryHome().tabItem { Label("Library", systemImage: "music.note.house") }
            PlaylistsView().tabItem { Label("Playlists", systemImage: "music.note.list") }
            AccountView().tabItem { Label("Account", systemImage: "person.crop.circle") }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { MiniPlayer().padding(.bottom, 52) }
    }
}

struct LibraryHome: View {
    @Environment(Session.self) private var session
    @Environment(LibraryScanner.self) private var scanner
    @Query(sort: \Track.title) private var tracks: [Track]
    @Query private var favs: [Favorite]

    private var favSet: Set<String> {
        Set(favs.filter { $0.username == session.user?.username }.map(\.pid))
    }
    private var artists: [(String, Int)] {
        Dictionary(grouping: tracks, by: \.artist).map { ($0.key, $0.value.count) }.sorted { $0.0 < $1.0 }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(scanner.status).font(.footnote).foregroundStyle(.secondary)
                    if scanner.denied {
                        Button("Open Settings") {
                            if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                        }
                    }
                }
                Section("Your library") {
                    NavigationLink("All songs (\(tracks.count))") { TrackListView(title: "All songs", tracks: tracks) }
                    NavigationLink("Favorites") {
                        TrackListView(title: "Favorites", tracks: tracks.filter { favSet.contains($0.pid) })
                    }
                    NavigationLink("Most played") {
                        TrackListView(title: "Most played", tracks: tracks.filter { $0.playCount > 0 }.sorted { $0.playCount > $1.playCount })
                    }
                    NavigationLink("Recently added") {
                        TrackListView(title: "Recently added", tracks: tracks.sorted { $0.addedOn > $1.addedOn })
                    }
                }
                Section("Artists") {
                    ForEach(artists, id: \.0) { a in
                        NavigationLink("\(a.0)  ·  \(a.1)") {
                            TrackListView(title: a.0, tracks: tracks.filter { $0.artist == a.0 })
                        }
                    }
                }
            }
            .navigationTitle("Redmax")
            .refreshable { }
        }
    }
}

struct TrackListView: View {
    let title: String
    let tracks: [Track]
    @Environment(\.modelContext) private var ctx
    @Environment(Session.self) private var session
    @Environment(Player.self) private var player
    @Query private var favs: [Favorite]
    @Query(sort: \Playlist.name) private var playlists: [Playlist]
    @State private var search = ""

    private var me: String { session.user?.username ?? "" }
    private var shown: [Track] {
        search.isEmpty ? tracks : tracks.filter {
            $0.title.localizedCaseInsensitiveContains(search) || $0.artist.localizedCaseInsensitiveContains(search)
            || $0.album.localizedCaseInsensitiveContains(search)
        }
    }
    private func isFav(_ t: Track) -> Bool { favs.contains { $0.username == me && $0.pid == t.pid } }

    private func toggleFav(_ t: Track) {
        if let f = favs.first(where: { $0.username == me && $0.pid == t.pid }) { ctx.delete(f) }
        else { ctx.insert(Favorite(username: me, pid: t.pid)) }
        try? ctx.save()
    }

    var body: some View {
        List {
            if !shown.isEmpty {
                Button { player.play(shown, at: 0) } label: {
                    Label("Play", systemImage: "play.fill").bold()
                }.tint(Theme.red)
            }
            ForEach(Array(shown.enumerated()), id: \.element.pid) { i, t in
                Button { player.play(shown, at: i) } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(t.title).foregroundStyle(player.current?.pid == t.pid ? Theme.red : .primary)
                            Text(t.artist).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if isFav(t) { Image(systemName: "heart.fill").foregroundStyle(Theme.red) }
                        Text(fmt(t.duration)).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .swipeActions { Button { toggleFav(t) } label: { Label("Favorite", systemImage: "heart") }.tint(Theme.red) }
                .contextMenu {
                    Button(isFav(t) ? "Remove favorite" : "Favorite") { toggleFav(t) }
                    Menu("Add to playlist") {
                        ForEach(playlists.filter { $0.owner == me }) { p in
                            Button(p.name) { if !p.pids.contains(t.pid) { p.pids.append(t.pid); try? ctx.save() } }
                        }
                    }
                }
            }
        }
        .navigationTitle(title)
        .searchable(text: $search, prompt: "Search songs, artists, albums")
    }
}

struct PlaylistsView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(Session.self) private var session
    @Query(sort: \Playlist.name) private var all: [Playlist]
    @Query private var tracks: [Track]
    @State private var newName = ""
    @State private var showNew = false

    private var mine: [Playlist] { all.filter { $0.owner == session.user?.username } }

    var body: some View {
        NavigationStack {
            List {
                ForEach(mine) { p in
                    NavigationLink("\(p.name)  ·  \(p.pids.count)") {
                        let byPid = Dictionary(uniqueKeysWithValues: tracks.map { ($0.pid, $0) })
                        TrackListView(title: p.name, tracks: p.pids.compactMap { byPid[$0] })
                    }
                }
                .onDelete { idx in idx.forEach { ctx.delete(mine[$0]) }; try? ctx.save() }
            }
            .navigationTitle("Playlists")
            .toolbar { Button { showNew = true } label: { Image(systemName: "plus") } }
            .alert("New playlist", isPresented: $showNew) {
                TextField("Name", text: $newName)
                Button("Create") {
                    let n = newName.trimmingCharacters(in: .whitespaces)
                    if !n.isEmpty, let u = session.user?.username { ctx.insert(Playlist(owner: u, name: n)); try? ctx.save() }
                    newName = ""
                }
                Button("Cancel", role: .cancel) { newName = "" }
            }
        }
    }
}

struct AccountView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(Session.self) private var session
    @Environment(LibraryScanner.self) private var scanner
    @Query private var tracks: [Track]

    var body: some View {
        NavigationStack {
            List {
                if let u = session.user {
                    Section {
                        LabeledContent("Name", value: u.fullName.isEmpty ? u.username : u.fullName)
                        LabeledContent("Username", value: u.username)
                        LabeledContent("Role", value: u.role)
                        if let l = u.lastLogin { LabeledContent("Last sign-in", value: l.formatted(date: .abbreviated, time: .shortened)) }
                    }
                }
                Section("Library") {
                    LabeledContent("Songs", value: "\(tracks.count)")
                    LabeledContent("Total plays", value: "\(tracks.reduce(0) { $0 + $1.playCount })")
                    Text(scanner.status).font(.footnote).foregroundStyle(.secondary)
                    Button("Scan iPhone music now") { scanner.start(ctx) }
                }
                Section { Button("Sign out", role: .destructive) { session.signOut(ctx) } }
            }
            .navigationTitle("Account")
        }
    }
}
