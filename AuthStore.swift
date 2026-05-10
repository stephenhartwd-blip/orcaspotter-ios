import Foundation
import AuthenticationServices
import CryptoKit
import Security
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class AuthStore: ObservableObject {
    @Published var firebaseUser: User? = Auth.auth().currentUser
    @Published var username: String? = nil

    @Published var isLoading: Bool = false
    @Published var lastError: String? = nil

    private var authListener: AuthStateDidChangeListenerHandle? = nil
    fileprivate var currentNonce: String? = nil

    var isAnonymous: Bool { firebaseUser?.isAnonymous ?? true }
    var uid: String? { firebaseUser?.uid }
    var hasProfile: Bool { !(firebaseUser?.isAnonymous ?? true) && (username?.isEmpty == false) }

    init() {
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            Task { @MainActor in
                self.firebaseUser = user
                await self.loadProfile()
            }
        }
        Task { await loadProfile() }
    }

    deinit {
        if let authListener {
            Auth.auth().removeStateDidChangeListener(authListener)
        }
    }

    // MARK: - Profile

    func loadProfile() async {
        guard let uid else {
            username = nil
            return
        }

        do {
            let snap = try await Firestore.firestore().collection("users").document(uid).getDocument()
            if let data = snap.data(), let name = data["username"] as? String, !name.isEmpty {
                username = name
            } else {
                username = nil
            }
        } catch {
            // Keep silent; app should still work.
        }
    }

    func ensureUserDoc() async {
        guard let uid else { return }
        let ref = Firestore.firestore().collection("users").document(uid)

        do {
            let snap = try await ref.getDocument()
            if snap.exists { return }
            try await ref.setData([
                "uid": uid,
                "createdAt": FieldValue.serverTimestamp()
            ], merge: true)
        } catch {
            // non-fatal
        }
    }

    /// Reserve a unique username.
    ///
    /// Writes:
    /// - usernames/{lower} -> { uid }
    /// - users/{uid}.username
    func setUsername(_ desired: String) async -> Bool {
        guard let uid else { return false }

        let trimmed = desired.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleaned = trimmed.replacingOccurrences(of: " ", with: "")
        let lower = cleaned.lowercased()

        guard validateUsername(cleaned) else {
            lastError = "Username must be 3–20 characters (letters, numbers, underscore)."
            return false
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let db = Firestore.firestore()
            let usernamesRef = db.collection("usernames").document(lower)
            let userRef = db.collection("users").document(uid)

            try await db.runTransaction { tx, errPtr in
                do {
                    let snap = try tx.getDocument(usernamesRef)
                    if snap.exists {
                        let existingUid = snap.data()?["uid"] as? String
                        if existingUid != uid {
                            errPtr?.pointee = NSError(domain: "AuthStore", code: 409, userInfo: [NSLocalizedDescriptionKey: "Username already taken."])
                            return nil
                        }
                    }

                    tx.setData(["uid": uid], forDocument: usernamesRef, merge: true)
                    tx.setData([
                        "uid": uid,
                        "username": cleaned,
                        "usernameLower": lower,
                        "updatedAt": FieldValue.serverTimestamp()
                    ], forDocument: userRef, merge: true)
                    return nil
                } catch {
                    errPtr?.pointee = error as NSError
                    return nil
                }
            }

            lastError = nil
            username = cleaned
            return true
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    func validateUsername(_ name: String) -> Bool {
        guard name.count >= 3, name.count <= 20 else { return false }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")
        return name.unicodeScalars.allSatisfy { allowed.contains($0) }
    }
}

// MARK: - Sign in with Apple (Firebase)

extension AuthStore {
    func prepareAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = randomNonceString()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)
    }

    func handleAppleCompletion(_ result: Result<ASAuthorization, Error>) async {
        switch result {
        case .failure(let error):
            lastError = error.localizedDescription
        case .success(let auth):
            guard let appleIDCredential = auth.credential as? ASAuthorizationAppleIDCredential else {
                lastError = "Apple sign-in failed."
                return
            }
            await signInWithAppleCredential(appleIDCredential)
        }
    }

    private func signInWithAppleCredential(_ credential: ASAuthorizationAppleIDCredential) async {
        guard let nonce = currentNonce else {
            lastError = "Missing sign-in nonce."
            return
        }

        guard let appleTokenData = credential.identityToken,
              let tokenString = String(data: appleTokenData, encoding: .utf8) else {
            lastError = "Unable to read Apple identity token."
            return
        }

        isLoading = true
        defer { isLoading = false }

        let oauth = OAuthProvider.credential(withProviderID: "apple.com", idToken: tokenString, rawNonce: nonce)

        do {
            if let current = Auth.auth().currentUser, current.isAnonymous {
                // Link onto anonymous user so we keep the same UID.
                _ = try await current.link(with: oauth)
            } else {
                _ = try await Auth.auth().signIn(with: oauth)
            }
            lastError = nil
            firebaseUser = Auth.auth().currentUser
            await ensureUserDoc()
            await loadProfile()
        } catch {
            lastError = error.localizedDescription
        }
    }
}

// MARK: - Nonce helpers

private func sha256(_ input: String) -> String {
    let inputData = Data(input.utf8)
    let hashed = SHA256.hash(data: inputData)
    return hashed.map { String(format: "%02x", $0) }.joined()
}

private func randomNonceString(length: Int = 32) -> String {
    precondition(length > 0)
    let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
    var result = ""
    var remaining = length

    while remaining > 0 {
        var randoms = [UInt8](repeating: 0, count: 16)
        let status = SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms)
        if status != errSecSuccess { fatalError("Unable to generate nonce.") }

        for r in randoms {
            if remaining == 0 { break }
            if r < charset.count {
                result.append(charset[Int(r)])
                remaining -= 1
            }
        }
    }
    return result
}
