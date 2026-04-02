
import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

class AuthViewModel: ObservableObject {
    @Published var currentUser: User?
    @Published var appUser: AppUser?
    @Published var userRole: String?
    @Published var isLoading = true
    @Published var errorMessage: String?

    private let db = Firestore.firestore()
    private var authListener: AuthStateDidChangeListenerHandle?

    init() {
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.currentUser = user
                if let user = user {
                    self?.fetchUserRole(uid: user.uid)
                } else {
                    self?.userRole = nil
                    self?.appUser = nil
                    self?.isLoading = false
                }
            }
        }
    }

    func login(username: String, password: String) {
        guard !username.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter both username and password."
            return
        }

        isLoading = true
        errorMessage = nil

        let email = "\(username.lowercased().trimmingCharacters(in: .whitespaces))@assettracker.app"

        print("[AUTH] Attempting login with email: \(email)")

        Auth.auth().signIn(withEmail: email, password: password) { [weak self] result, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("[AUTH] Login error: \(error.localizedDescription)")
                    self?.errorMessage = "Invalid username or password."
                    self?.isLoading = false
                } else {
                    print("[AUTH] Login success. UID: \(result?.user.uid ?? "nil")")
                    // fetchUserRole will be called by the auth state listener
                }
            }
        }
    }

    func logout() {
        do {
            try Auth.auth().signOut()
            DispatchQueue.main.async {
                self.currentUser = nil
                self.appUser = nil
                self.userRole = nil
                self.errorMessage = nil
            }
        } catch {
            print("[AUTH] Logout error: \(error.localizedDescription)")
        }
    }

    private func fetchUserRole(uid: String) {
        print("[AUTH] Fetching role for UID: \(uid)")

        db.collection("users").document(uid).getDocument { [weak self] snapshot, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("[AUTH] Firestore error: \(error.localizedDescription)")
                    self?.errorMessage = "Failed to load profile."
                    self?.isLoading = false
                    return
                }

                guard let data = snapshot?.data() else {
                    print("[AUTH] No user document found for UID: \(uid)")
                    self?.errorMessage = "User profile not found. Please contact admin."
                    self?.isLoading = false
                    return
                }

                // FIXED: normalize role string to lowercase and trim whitespace
                let rawRole = data["role"] as? String ?? ""
                let role = rawRole.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
                let username = data["username"] as? String ?? ""

                print("[AUTH] Raw role from Firestore: '\(rawRole)'")
                print("[AUTH] Normalized role: '\(role)' for username: '\(username)'")

                self?.userRole = role
                self?.appUser = AppUser(uid: uid, username: username, role: role)
                self?.isLoading = false
            }
        }
    }

    deinit {
        if let listener = authListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }
}
