

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        Group {
            if authViewModel.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Loading...")
                        .foregroundColor(.secondary)
                }
            } else if authViewModel.currentUser == nil {
                LoginView()
            } else if let role = authViewModel.userRole {
                // FIXED: uses .lowercased().trimmingCharacters so "Technician" or " technician " all work
                switch role.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) {
                case "technician":
                    TechnicianDashboardView()
                case "supervisor":
                    SupervisorDashboardView()
                default:
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.orange)
                        Text("Unknown role: \"\(role)\"")
                            .font(.headline)
                        Text("Please contact admin to fix your account role in Firestore.\nExpected: \"technician\" or \"supervisor\"")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Sign Out") {
                            authViewModel.logout()
                        }
                        .foregroundColor(.red)
                    }
                    .padding()
                }
            } else {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Fetching profile...")
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}
