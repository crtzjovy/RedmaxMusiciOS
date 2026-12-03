import SwiftUI
import SwiftData
import Combine

enum Theme {
    static let red = Color(red: 0.898, green: 0.157, blue: 0.231)   // #E5283B
    static let panel = Color(red: 0.071, green: 0.071, blue: 0.071) // #121212
    // Light "Redmax" look used on the login and welcome screens
    static let pink = Color(red: 1.0, green: 0.294, blue: 0.490)    // #FF4B7D
    static let orange = Color(red: 1.0, green: 0.624, blue: 0.263)  // #FF9F43
    static let ink = Color(red: 0.078, green: 0.078, blue: 0.102)   // #14141A
    static let muted = Color(red: 0.42, green: 0.42, blue: 0.48)
    static let logoGradient = LinearGradient(colors: [pink, orange], startPoint: .topLeading, endPoint: .bottomTrailing)
}

@main
struct RedmaxApp: App {
    @State private var session = Session()
    @State private var player = Player()
    @State private var scanner = LibraryScanner()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session).environment(player).environment(scanner)
                .preferredColorScheme(.dark)
                .tint(Theme.red)
        }
        .modelContainer(for: [AppUser.self, Track.self, Favorite.self, Playlist.self, UsageSession.self])
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(Session.self) private var session
    @Environment(Player.self) private var player
    @Environment(LibraryScanner.self) private var scanner
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if session.user == nil { LoginView() }
            else if session.showWelcome { WelcomeView() }
            else { MainView() }
        }
        .task {
            session.seedAdmin(ctx)
            player.onPlayed = { t in t.playCount += 1; try? ctx.save() }
        }
        .onChange(of: session.user?.username) { _, u in
            if u != nil { scanner.start(ctx) }
        }
        .onChange(of: phase) { _, p in
            if p == .active, session.user != nil { scanner.scan(ctx) }
            if p != .active, session.user != nil { session.touch(ctx) }
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            if session.user != nil { session.touch(ctx) }
        }
    }
}
