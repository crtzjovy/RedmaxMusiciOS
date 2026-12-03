import SwiftUI
import SwiftData

/// Shown right after sign-in: greeting, library tiles, 7-day usage chart, account card and an 8-second loading bar.
struct WelcomeView: View {
    @Environment(Session.self) private var session
    @Query private var tracks: [Track]
    @Query private var favs: [Favorite]
    @Query private var playlists: [Playlist]
    @Query private var sessions: [UsageSession]
    @State private var start = Date()
    @State private var finished = false

    private let loadSeconds = 8.0
    private let stepNames = ["Signing you in", "Loading your library", "Syncing playlists", "Starting the player"]
    private let stepAt: [Double] = [0, 25, 55, 85]

    private var me: String { session.user?.username ?? "" }
    private var mySessions: [UsageSession] { sessions.filter { $0.username == me } }
    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 12 ? "Good morning" : (h < 18 ? "Good afternoon" : "Good evening")
    }
    private var displayName: String {
        guard let u = session.user else { return "" }
        return u.fullName.isEmpty ? u.username : u.fullName
    }
    private var initials: String {
        let parts = displayName.split(separator: " ").prefix(2).compactMap { $0.first }
        return String(parts).uppercased()
    }

    var body: some View {
        TimelineView(.animation) { ctx in
            let pct = min(100.0, ctx.date.timeIntervalSince(start) / loadSeconds * 100)
            content(pct: pct)
                .onChange(of: pct >= 100) { _, done in if done { finish() } }
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .preferredColorScheme(.light)
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        session.showWelcome = false
    }

    private var background: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(colors: [Color(red: 0.96, green: 0.78, blue: 0.85),
                                    Color(red: 0.91, green: 0.89, blue: 0.93),
                                    Color(red: 0.92, green: 0.80, blue: 0.74)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: "music.note")
                .font(.system(size: 320, weight: .regular))
                .foregroundStyle(Theme.pink.opacity(0.10))
                .offset(x: 70, y: 120)
        }
        .clipped()
        .ignoresSafeArea()
    }

    private func content(pct: Double) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 10) {
                    LogoBadge(size: 34)
                    Text("Redmax").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.ink)
                }
                Spacer()
                Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("\(greeting),").font(.title3).foregroundStyle(Theme.muted).padding(.top, 6)
                    Text(displayName).font(.system(size: 50, weight: .heavy)).foregroundStyle(Theme.ink)
                        .lineLimit(2).minimumScaleFactor(0.55)
                    Text("Welcome to Redmax. Your music, your library.").font(.subheadline).foregroundStyle(Theme.muted)
                    HStack(spacing: 10) {
                        tile("music.note", "\(tracks.count)", "Songs in library")
                        tile("heart.fill", "\(favs.filter { $0.username == me }.count)", "Your favorites")
                        tile("list.bullet", "\(playlists.filter { $0.owner == me }.count)", "Your playlists")
                    }
                    usageCard
                    accountCard
                }
            }
            .scrollIndicators(.hidden)
            loadingArea(pct: pct)
        }
        .padding(.horizontal, 22).padding(.vertical, 14)
        .background(background)
    }

    private func iconCircle(_ name: String, size: CGFloat = 30) -> some View {
        Circle().fill(Theme.logoGradient).frame(width: size, height: size)
            .overlay(Image(systemName: name).font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(.white))
    }

    private var card: some ShapeStyle { Color.white.opacity(0.85) }

    private func tile(_ icon: String, _ value: String, _ caption: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            iconCircle(icon)
            Text(value).font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.ink)
            Text(caption).font(.system(size: 10)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(12)
        .background(card, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }

    private var usageCard: some View {
        let mins = Usage.minutes(mySessions, days: 7)
        let peak = max(mins.max() ?? 1, 1)
        let today = Calendar.current.startOfDay(for: Date())
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                iconCircle("clock")
                VStack(alignment: .leading, spacing: 0) {
                    Text(Usage.short(Usage.total(mySessions))).font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.ink)
                    Text("Time with Redmax").font(.caption2).foregroundStyle(Theme.muted)
                }
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(0..<7, id: \.self) { i in
                    let day = Calendar.current.date(byAdding: .day, value: i - 6, to: today)!
                    let isToday = i == 6
                    VStack(spacing: 4) {
                        Text(isToday ? "\(mins[i]) min" : " ").font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.5)
                        RoundedRectangle(cornerRadius: 5)
                            .fill(mins[i] == 0 ? AnyShapeStyle(Color.gray.opacity(0.2)) : AnyShapeStyle(Theme.logoGradient))
                            .frame(height: mins[i] == 0 ? 3 : max(8, CGFloat(mins[i]) / CGFloat(peak) * 60))
                        Text(String(day.formatted(.dateTime.weekday(.abbreviated)).prefix(2)))
                            .font(.system(size: 10, weight: isToday ? .bold : .regular))
                            .foregroundStyle(isToday ? Theme.ink : Theme.muted)
                    }.frame(maxWidth: .infinity)
                }
            }.frame(height: 90, alignment: .bottom)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(card, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }

    private var accountCard: some View {
        let u = session.user
        return VStack(spacing: 8) {
            Circle().fill(Theme.logoGradient).frame(width: 76, height: 76)
                .overlay(Text(initials).font(.system(size: 30, weight: .heavy)).foregroundStyle(.white))
            HStack(spacing: 6) {
                Circle().fill(Color.green).frame(width: 7, height: 7)
                Text("Signed in").font(.caption.bold()).foregroundStyle(Color.green)
            }
            .padding(.horizontal, 12).padding(.vertical, 4).background(Color.green.opacity(0.15), in: Capsule())
            VStack(alignment: .leading, spacing: 0) {
                row("FULL NAME", u?.fullName.isEmpty == false ? u!.fullName : (u?.username ?? ""))
                row("USERNAME", u?.username ?? "")
                row("ACCOUNT TYPE", (u?.role ?? "").capitalized)
                row("MEMBER SINCE", u?.createdAt.formatted(.dateTime.day().month(.wide).year()) ?? "")
                row("LAST SIGN-IN", session.previousLogin?.formatted(.dateTime.day().month(.abbreviated).year().hour().minute()) ?? "First sign-in", last: true)
            }
        }
        .padding(16).frame(maxWidth: .infinity)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
    }

    private func row(_ cap: String, _ value: String, last: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(cap).font(.system(size: 10, weight: .semibold)).foregroundStyle(Theme.muted)
            Text(value).font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.ink)
            if !last { Divider().padding(.top, 4) }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
    }

    private func loadingArea(pct: Double) -> some View {
        let step = stepAt.lastIndex(where: { pct >= $0 }) ?? 0
        return VStack(spacing: 8) {
            HStack(alignment: .center, spacing: 2) {
                ForEach(0..<72, id: \.self) { i in
                    let h = 8 + abs(sin(Double(i) * 0.55)) * 24 + abs(sin(Double(i) * 1.7)) * 10
                    Capsule()
                        .fill(Double(i) / 72 * 100 < pct ? AnyShapeStyle(Theme.pink) : AnyShapeStyle(Color.gray.opacity(0.35)))
                        .frame(height: h)
                }
            }.frame(height: 46)
            HStack(alignment: .lastTextBaseline) {
                Text(pct >= 100 ? "Ready" : stepNames[step] + "...").font(.subheadline).foregroundStyle(Theme.muted)
                Spacer()
                Text("\(Int(pct))%").font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.ink)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.35))
                    Capsule().fill(Theme.pink).frame(width: g.size.width * pct / 100)
                }
            }.frame(height: 5)
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { i in
                    let done = pct >= 100 || (i < 3 && pct >= stepAt[i + 1])
                    let now = !done && i == step
                    HStack(spacing: 5) {
                        Image(systemName: done ? "checkmark.circle.fill" : (now ? "circle.dashed" : "circle"))
                            .foregroundStyle(done || now ? Theme.pink : Theme.muted.opacity(0.6))
                        Text(stepNames[i]).font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.6)
                            .foregroundStyle(done || now ? Theme.ink : Theme.muted)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }.padding(.top, 4)
            Text("Tap anywhere to skip").font(.system(size: 10)).foregroundStyle(Theme.muted)
        }
    }
}
