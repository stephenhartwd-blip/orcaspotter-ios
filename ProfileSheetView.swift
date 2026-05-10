import SwiftUI
import AuthenticationServices

struct ProfileSheetView: View {
    @EnvironmentObject var auth: AuthStore
    @EnvironmentObject var community: CommunityStore
    @EnvironmentObject var subs: SubscriptionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var usernameInput = ""

    var body: some View {
        ZStack {
            Image("backround")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    .black.opacity(0.15),
                    .black.opacity(0.36),
                    .black.opacity(0.58)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            NavigationStack {
                Group {
                    if auth.hasProfile {
                        profileBody
                    } else {
                        profileGate
                    }
                }
                .navigationTitle("Profile")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(.black.opacity(0.45), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .task { community.start() }
    }

    private var profileGate: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 10)

            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 52))
                .foregroundStyle(.white)

            Text("Create your profile")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)

            Text("Map access can stay anonymous, but the community feed needs a profile.")
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white.opacity(0.88))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 26)

            if auth.isAnonymous {
                SignInWithAppleButton(.signIn) { request in
                    auth.prepareAppleRequest(request)
                } onCompletion: { result in
                    Task { await auth.handleAppleCompletion(result) }
                }
                .signInWithAppleButtonStyle(.white)
                .frame(height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 24)
            } else {
                VStack(spacing: 10) {
                    Text("Pick a unique username")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)

                    TextField("e.g. orca_lover", text: $usernameInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(.white.opacity(0.18), lineWidth: 1)
                        )
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)

                    Button {
                        Task { _ = await auth.setUsername(usernameInput) }
                    } label: {
                        Text("Continue")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                LinearGradient(
                                    colors: [Color.blue.opacity(0.85), Color.cyan.opacity(0.85)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(.white.opacity(0.18), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 24)
                    .disabled(auth.isLoading)
                }
            }

            if let err = auth.lastError, !err.isEmpty {
                Text(err)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Spacer()
        }
    }

    private var profileBody: some View {
        ScrollView {
            VStack(spacing: 14) {
                headerCard
                notificationsCard
                manageCard
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .scrollIndicators(.hidden)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(auth.username ?? "")
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(.white)
                    Text(subs.isGrandfathered && !subs.hasPremium ? "Grandfathered access" : (subs.hasPremium ? "Premium" : "Free"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.80))
                }
                Spacer()
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(.white.opacity(0.95))
            }
        }
        .padding(16)
        .background(.black.opacity(0.30), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Notifications")
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)
                Spacer()
                if community.unreadNotificationCount > 0 {
                    Text("\(community.unreadNotificationCount)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.12), in: Capsule())
                }
            }

            if community.notifications.isEmpty {
                Text("No likes yet — post a photo to get the party started 🐋")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
            } else {
                VStack(spacing: 10) {
                    ForEach(community.notifications.prefix(20)) { n in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: n.type == "like" ? "heart.fill" : "bell.fill")
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(.white.opacity(0.10), in: Circle())
                                .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))

                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(n.fromUsername) liked your photo")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                Text(n.createdAtText)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                            Spacer()

                            if !n.isRead {
                                Circle()
                                    .fill(.white.opacity(0.85))
                                    .frame(width: 8, height: 8)
                                    .padding(.top, 6)
                            }
                        }
                        .padding(12)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(.white.opacity(0.12), lineWidth: 1)
                        )
                    }
                }

                Button {
                    Task { await community.markAllNotificationsRead() }
                } label: {
                    Text("Mark all as read")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(.black.opacity(0.40), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(.black.opacity(0.30), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var manageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Subscription")
                .font(.headline.weight(.heavy))
                .foregroundStyle(.white)

            Button {
                if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                    openURL(url)
                }
            } label: {
                HStack {
                    Image(systemName: "creditcard")
                    Text("Manage subscription")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.14), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            Button {
                Task { await subs.restorePurchases() }
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Restore purchases")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.14), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            if let msg = subs.lastError {
                Text(msg)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(16)
        .background(.black.opacity(0.30), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }
}
