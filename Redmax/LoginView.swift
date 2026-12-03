import SwiftUI
import SwiftData

struct LogoBadge: View {
    var size: CGFloat = 56
    var body: some View {
        Circle().fill(Theme.logoGradient).frame(width: size, height: size)
            .overlay(Image(systemName: "music.note").font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(.white))
    }
}

struct LoginView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(Session.self) private var session
    @State private var username = ""
    @State private var fullName = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var creating = false
    @State private var message = ""
    @FocusState private var focus: Field?
    enum Field { case name, user, pass }

    var body: some View {
        ZStack {
            Color(red: 0.90, green: 0.90, blue: 0.93).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    LogoBadge().padding(.top, 34)
                    Text(creating ? "Create your account" : "Log in to Redmax")
                        .font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.ink).padding(.top, 14)
                    Text("Your music. Your library.").font(.subheadline).foregroundStyle(Theme.muted).padding(.top, 4)

                    VStack(alignment: .leading, spacing: 6) {
                        if creating {
                            label("Full name")
                            box(TextField("", text: $fullName).focused($focus, equals: .name), active: focus == .name)
                        }
                        label("Username")
                        box(TextField("", text: $username).focused($focus, equals: .user)
                                .textInputAutocapitalization(.never).autocorrectionDisabled(), active: focus == .user)
                        label("Password").padding(.top, 8)
                        box(Group {
                            if showPassword { TextField("", text: $password) } else { SecureField("", text: $password) }
                        }.focused($focus, equals: .pass).textInputAutocapitalization(.never).autocorrectionDisabled(),
                            active: focus == .pass)
                        Button { showPassword.toggle() } label: {
                            HStack(spacing: 8) {
                                Image(systemName: showPassword ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(showPassword ? Theme.red : Theme.muted)
                                Text("Show password").font(.footnote).foregroundStyle(Theme.muted)
                            }
                        }.padding(.top, 6)
                    }
                    .padding(.top, 26)

                    if !message.isEmpty {
                        Text(message).font(.footnote).foregroundStyle(Theme.red).multilineTextAlignment(.center).padding(.top, 14)
                    }

                    Button(action: submit) {
                        Text(creating ? "Create account" : "Sign in").font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.black).frame(maxWidth: .infinity).frame(height: 54)
                            .background(Theme.red, in: Capsule())
                    }
                    .disabled(session.isLocked).opacity(session.isLocked ? 0.5 : 1).padding(.top, 34)

                    Button { creating.toggle(); message = "" } label: {
                        Text(creating ? "I already have an account" : "New here? Create an account")
                            .font(.footnote).underline().foregroundStyle(Theme.ink)
                    }.padding(.top, 20).padding(.bottom, 34)
                }
                .padding(.horizontal, 28)
                .background(.white, in: RoundedRectangle(cornerRadius: 24))
                .padding(.horizontal, 18).padding(.vertical, 24)
            }
        }
        .preferredColorScheme(.light)
        .onSubmit { submit() }
    }

    private func label(_ t: String) -> some View {
        Text(t).font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
    }

    private func box<V: View>(_ field: V, active: Bool) -> some View {
        field.foregroundStyle(Theme.ink).padding(.horizontal, 14).frame(height: 48)
            .background(.white, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? Theme.ink : Color.gray.opacity(0.55), lineWidth: active ? 2 : 1))
    }

    private func submit() {
        let err = creating
            ? session.register(ctx, username: username, fullName: fullName, password: password)
            : session.signIn(ctx, username: username, password: password)
        message = err ?? ""
        if err == nil { password = "" }
    }
}
