import SwiftUI
import AuthenticationServices

/// Forced onboarding for new (non-grandfathered, non-subscribed) users.
///
/// Flow:
/// 1) How it works
/// 2) Sign in with Apple
/// 3) Choose username
/// 4) Paywall
struct OnboardingFlowView: View {
    @EnvironmentObject var auth: AuthStore
    @EnvironmentObject var subStore: SubscriptionStore

    private enum Step { case howItWorks, signIn, username, paywall }
    @State private var step: Step = .howItWorks

    var body: some View {
        ZStack {
            Image("backround")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    .black.opacity(0.10),
                    .black.opacity(0.25),
                    .black.opacity(0.45)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            switch step {
            case .howItWorks:
                HowItWorksPager {
                    step = .signIn
                }

            case .signIn:
                SignInStep(
                    onSignedIn: {
                        step = (auth.username == nil ? .username : .paywall)
                    }
                )

            case .username:
                UsernameStep(onDone: {
                    step = .paywall
                })

            case .paywall:
                PaywallStep()
            }
        }
        .task {
            // If user restores purchase from outside, bail to map automatically.
            if subStore.hasPremium { /* parent view will switch to map */ }
        }
    }
}

// MARK: - How it works

private struct HowItWorksPager: View {
    var onContinue: () -> Void
    @State private var page = 0

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 12)

            Image("orcahome")
                .resizable()
                .scaledToFit()
                .frame(height: 130)
                .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)

            Text("How it works")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)

            TabView(selection: $page) {
                HowCard(
                    title: "Explore the map",
                    subtitle: "Clear pins, trusted reports, and wildlife-safe tips — all in one place.",
                    icon: "map.fill"
                )
                .tag(0)

                HowCard(
                    title: "Community feed",
                    subtitle: "Post photos, comment, and like other sightings — and get notified when people like yours.",
                    icon: "person.2.fill"
                )
                .tag(1)

                HowCard(
                    title: "Always fresh",
                    subtitle: "Whale pins update about every 6 hours — so you can plan your day with confidence.",
                    icon: "clock.fill"
                )
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 260)
            .padding(.horizontal, 20)

            Spacer(minLength: 0)

            Button {
                onContinue()
            } label: {
                Text("Continue")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(.white.opacity(0.18), lineWidth: 1)
                    )
                    .padding(.horizontal, 24)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 26)
        }
    }
}

private struct HowCard: View {
    let title: String
    let subtitle: String
    let icon: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .padding(14)
                .background(.white.opacity(0.10), in: Circle())

            Text(title)
                .font(.title2.weight(.heavy))
                .foregroundStyle(.white)

            Text(subtitle)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }
}

// MARK: - Sign in step

private struct SignInStep: View {
    @EnvironmentObject var auth: AuthStore
    var onSignedIn: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 18)

            Text("Create your profile")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)

            Text("Sign in with Apple to post photos, like, and comment.\n(Existing users can still use the map without signing in.)")
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Spacer(minLength: 0)

            SignInWithAppleButton(.signIn) { request in
                auth.prepareAppleRequest(request)
            } onCompletion: { result in
                Task {
                    await auth.handleAppleCompletion(result)
                    if !auth.isAnonymous { onSignedIn() }
                }
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 52)
            .padding(.horizontal, 24)
            .cornerRadius(14)

            if let err = auth.lastError, !err.isEmpty {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Spacer(minLength: 26)
        }
    }
}

// MARK: - Username step

private struct UsernameStep: View {
    @EnvironmentObject var auth: AuthStore
    var onDone: () -> Void

    @State private var name: String = ""
    @State private var isSaving: Bool = false

    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 18)

            Text("Pick a username")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)

            Text("This shows on your posts and comments.")
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))

            VStack(spacing: 10) {
                TextField("e.g. orcaFan99", text: $name)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(.white.opacity(0.14), lineWidth: 1)
                    )
                    .padding(.horizontal, 24)

                Text("3–20 chars • letters/numbers/_")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
            }

            Spacer(minLength: 0)

            Button {
                Task {
                    isSaving = true
                    let ok = await auth.setUsername(name)
                    isSaving = false
                    if ok { onDone() }
                }
            } label: {
                Text(isSaving ? "Saving…" : "Continue")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(.white.opacity(0.18), lineWidth: 1)
                    )
                    .padding(.horizontal, 24)
            }
            .buttonStyle(.plain)
            .disabled(isSaving)

            if let err = auth.lastError, !err.isEmpty {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Spacer(minLength: 26)
        }
    }
}

// MARK: - Paywall step

private struct PaywallStep: View {
    @EnvironmentObject var subStore: SubscriptionStore

    var body: some View {
        VStack(spacing: 0) {
            PaywallView(showsClose: false)

            // If they purchase, the parent (FindWhalesFlowView) swaps to MapPage.
            if subStore.hasPremium {
                Text("Launching map…")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.bottom, 18)
            }
        }
    }
}
