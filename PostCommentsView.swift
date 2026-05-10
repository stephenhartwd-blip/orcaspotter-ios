import SwiftUI
import FirebaseFirestore

struct PostCommentsView: View {
    @EnvironmentObject var auth: AuthStore
    @EnvironmentObject var community: CommunityStore
    @Environment(\.dismiss) private var dismiss

    let post: CommunityPost

    @State private var commentText = ""
    @State private var comments: [CommunityComment] = []
    @State private var listener: AnyObject? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Image("backround")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                LinearGradient(
                    colors: [
                        .black.opacity(0.18),
                        .black.opacity(0.38),
                        .black.opacity(0.58)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(comments) { c in
                                CommentRow(comment: c)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }

                    composer
                }
            }
            .navigationTitle("Comments")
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
        .onAppear {
            let reg = community.commentsListener(for: post.id) { items in
                self.comments = items
            }
            self.listener = reg
        }
        .onDisappear {
            (listener as? ListenerRegistration)?.remove()
            listener = nil
        }
    }

    private var composer: some View {
        VStack(spacing: 10) {
            Divider().opacity(0.15)

            HStack(spacing: 10) {
                TextField("Write a comment…", text: $commentText)
                    .textInputAutocapitalization(.sentences)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(.white.opacity(0.14), lineWidth: 1)
                    )
                    .foregroundStyle(.white)

                Button {
                    Task { await submitComment() }
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(.black.opacity(0.45), in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
        }
        .background(.black.opacity(0.15))
    }

    private var canSend: Bool {
        auth.hasProfile && !commentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submitComment() async {
        let text = commentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        commentText = ""
        await community.addComment(postId: post.id, text: text)
    }
}

private struct CommentRow: View {
    let comment: CommunityComment

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(comment.username)
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(.white)
                Spacer()
                Text(comment.createdAtText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
            }

            Text(comment.text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.90))
        }
        .padding(14)
        .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }
}
