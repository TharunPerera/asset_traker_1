


import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var username = ""
    @State private var password = ""
    @FocusState private var focus: Field?

    enum Field { case username, password }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue, Color.indigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "location.circle.fill")
                            .font(.system(size: 72))
                            .foregroundColor(.white)

                        Text("Asset Tracker")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)

                        Text("Sign in to continue")
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(.top, 80)

                    // Fields
                    VStack(spacing: 14) {
                        HStack(spacing: 12) {
                            Image(systemName: "person.fill")
                                .foregroundColor(.gray)
                                .frame(width: 20)
                            TextField("Username", text: $username)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                                .focused($focus, equals: .username)
                                .submitLabel(.next)
                                .onSubmit { focus = .password }
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)

                        HStack(spacing: 12) {
                            Image(systemName: "lock.fill")
                                .foregroundColor(.gray)
                                .frame(width: 20)
                            SecureField("Password", text: $password)
                                .focused($focus, equals: .password)
                                .submitLabel(.go)
                                .onSubmit { doLogin() }
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal, 28)

                    // Error
                    if let err = authViewModel.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.yellow)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                    }

                    // Button
                    Button(action: doLogin) {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView().tint(.indigo)
                            } else {
                                Text("Sign In")
                                    .fontWeight(.bold)
                                    .font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(16)
                        .background(Color.white)
                        .foregroundColor(.indigo)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal, 28)
                    .disabled(authViewModel.isLoading)
                }
                .padding(.bottom, 60)
            }
        }
    }

    private func doLogin() {
        focus = nil
        authViewModel.login(username: username, password: password)
    }
}
