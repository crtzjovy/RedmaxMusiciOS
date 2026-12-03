import Foundation
import CommonCrypto
import SwiftData
import Observation

enum Auth {
    static func derive(_ password: String, salt: Data) -> Data {
        var key = [UInt8](repeating: 0, count: 32)
        let saltBytes = [UInt8](salt)
        _ = CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), password, password.utf8.count,
                                 saltBytes, saltBytes.count,
                                 CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 100_000,
                                 &key, key.count)
        return Data(key)
    }
    static func newSalt() -> Data {
        Data((0..<16).map { _ in UInt8.random(in: 0...255) })
    }
}

@MainActor @Observable final class Session {
    var user: AppUser?
    var failed = 0
    var lockedUntil: Date?
    var showWelcome = false
    var previousLogin: Date?
    private var usage: UsageSession?
    static let maxAttempts = 3
    static let lockSeconds = 5.0

    var isLocked: Bool { (lockedUntil ?? .distantPast) > Date() }

    func seedAdmin(_ ctx: ModelContext) {
        let n = (try? ctx.fetchCount(FetchDescriptor<AppUser>())) ?? 0
        if n == 0 {
            let s = Auth.newSalt()
            ctx.insert(AppUser(username: "admin", fullName: "Administrator", role: "admin",
                               salt: s, hash: Auth.derive("admin123", salt: s)))
            try? ctx.save()
        }
    }

    func register(_ ctx: ModelContext, username: String, fullName: String, password: String) -> String? {
        let u = username.trimmingCharacters(in: .whitespaces).lowercased()
        if u.isEmpty { return "Enter a username." }
        if password.count < 4 { return "Password must be at least 4 characters." }
        let existing = try? ctx.fetch(FetchDescriptor<AppUser>(predicate: #Predicate { $0.username == u }))
        if let e = existing, !e.isEmpty { return "That username is taken." }
        let s = Auth.newSalt()
        let user = AppUser(username: u, fullName: fullName, role: "listener", salt: s, hash: Auth.derive(password, salt: s))
        ctx.insert(user); try? ctx.save()
        previousLogin = nil
        user.lastLogin = Date(); self.user = user
        begin(ctx, user)
        return nil
    }

    func signIn(_ ctx: ModelContext, username: String, password: String) -> String? {
        if isLocked { return "Too many attempts. Wait a few seconds." }
        let u = username.trimmingCharacters(in: .whitespaces).lowercased()
        let found = (try? ctx.fetch(FetchDescriptor<AppUser>(predicate: #Predicate { $0.username == u })))?.first
        if let f = found, Auth.derive(password, salt: f.salt) == f.hash {
            failed = 0; previousLogin = f.lastLogin; f.lastLogin = Date(); try? ctx.save(); user = f; begin(ctx, f); return nil
        }
        failed += 1
        if failed >= Session.maxAttempts {
            failed = 0; lockedUntil = Date().addingTimeInterval(Session.lockSeconds)
            return "Too many wrong tries. Locked for \(Int(Session.lockSeconds)) seconds."
        }
        return "Wrong username or password. (\(Session.maxAttempts - failed) tries left)"
    }

    private func begin(_ ctx: ModelContext, _ u: AppUser) {
        let s = UsageSession(username: u.username)
        ctx.insert(s); try? ctx.save()
        usage = s; showWelcome = true
    }

    /// Keeps "ended" moving while Redmax is open (called every minute and when leaving the app).
    func touch(_ ctx: ModelContext) {
        usage?.ended = Date(); try? ctx.save()
    }

    func signOut(_ ctx: ModelContext) { touch(ctx); usage = nil; user = nil; showWelcome = false }
}
