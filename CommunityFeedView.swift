import SwiftUI
import AuthenticationServices

/// Community feed (photos + likes + comments).
///
/// Access rules:
/// - Requires a profile (Apple-linked Firebase user + unique username).
/// - Subscription/grandfathering is handled earlier (MapPage is only reachable once allowed).
struct CommunityFeedView: View {
    @EnvironmentObject var auth: AuthStore
    @EnvironmentObject var community: CommunityStore
    @Environment(\.dismiss) private var dismiss

    @State private var showingComposer = false

    var body: some View {
        ZStack {
            Image("backround")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    .black.opacity(0.10),
                    .black.opacity(0.22),
                    .black.opacity(0.40)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            NavigationStack {
                Group {
                    if auth.hasProfile {
                        feedBody
                    } else {
                        ProfileRequiredView()
                    }
                }
                .navigationTitle("Community")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(.black.opacity(0.40), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingComposer = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                Text("Post")
                            }
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(.black.opacity(0.45), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(!auth.hasProfile)
                    }
                }
            }
        }
        .sheet(isPresented: $showingComposer) {
            PostComposerView()
        }
        .task {
            community.start()
        }
    }

    private var feedBody: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                if let err = community.lastError, !err.isEmpty {
                    Text(err)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(.white.opacity(0.14), lineWidth: 1)
                        )
                        .padding(.horizontal, 16)
                }

                ForEach(community.posts) { post in
                    CommunityPostCard(post: post)
                        .padding(.horizontal, 16)
                }
            }
            .padding(.vertical, 14)
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: - Profile required

private struct ProfileRequiredView: View {
    @EnvironmentObject var auth: AuthStore

    @State private var usernameInput = ""

    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 20)

            Image(systemName: "person.crop.circle.badge.checkmark")
                .font(.system(size: 54, weight: .regular))
                .foregroundStyle(.white)

            Text("Create a profile to use the community feed")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text("You’ll sign in with Apple and pick a unique username. No profile → no feed.")
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white.opacity(0.88))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            VStack(spacing: 12) {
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
                        Text("Pick your username")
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
                            Task {
                                _ = await auth.setUsername(usernameInput)
                            }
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
            }

            Spacer()
        }
    }
}

// MARK: - Post Card

private struct CommunityPostCard: View {
    @EnvironmentObject var community: CommunityStore
    @EnvironmentObject var auth: AuthStore

    let post: CommunityPost

    @State private var isLiked = false
    @State private var showingComments = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(post.username)
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)

                Spacer()

                Text(post.createdAtText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.80))
            }

            if let urlString = post.photoURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(.white.opacity(0.10))
                            ProgressView().tint(.white)
                        }
                        .frame(height: 220)
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 220)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    case .failure:
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(.white.opacity(0.10))
                            .frame(height: 220)
                    @unknown default:
                        EmptyView()
                    }
                }
            }

            HStack(spacing: 10) {
                Text(post.species)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.35), in: Capsule())

                Text(post.caption)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(4)

                Spacer(minLength: 0)
            }

            HStack(spacing: 14) {
                Button {
                    Task {
                        await community.toggleLike(post: post)
                        isLiked = await community.isLiked(postId: post.id)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                        Text("\(post.likesCount)")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.10), in: Capsule())
                    .overlay(
                        Capsule().stroke(.white.opacity(0.14), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    showingComments = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "text.bubble")
                        Text("\(post.commentsCount)")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.10), in: Capsule())
                    .overlay(
                        Capsule().stroke(.white.opacity(0.14), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Spacer()
            }
        }
        .padding(16)
        .background(
            .black.opacity(0.30),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
        .task {
            isLiked = await community.isLiked(postId: post.id)
        }
        .sheet(isPresented: $showingComments) {
            PostCommentsView(post: post)
        }
    }
}
