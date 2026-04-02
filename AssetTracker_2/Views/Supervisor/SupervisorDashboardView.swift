

import SwiftUI
import FirebaseAuth

struct SupervisorDashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = SupervisorViewModel()
    @State private var showLogoutAlert = false
    @State private var showMap = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if viewModel.assets.isEmpty {
                    emptyState
                } else {
                    assetList
                }
            }
            .navigationTitle("Assets")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Logout") { showLogoutAlert = true }
                        .foregroundColor(.red)
                }
            }
            .alert("Sign Out", isPresented: $showLogoutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Sign Out", role: .destructive) { authViewModel.logout() }
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .fullScreenCover(isPresented: $showMap) {
                if viewModel.selectedAsset != nil {
                    SupervisorMapView(viewModel: viewModel, isPresented: $showMap)
                }
            }
        }
        .onAppear {
            if let uid = authViewModel.currentUser?.uid {
                viewModel.configure(uid: uid)
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 64))
                .foregroundColor(.gray.opacity(0.4))
            Text("No Assets Yet")
                .font(.title2.weight(.semibold))
                .foregroundColor(.secondary)
            Text("Technicians haven't created any assets.\nThey will appear here once created.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
    }

    // MARK: - Asset List
    private var assetList: some View {
        List {
            ForEach(viewModel.assets) { asset in
                VStack(alignment: .leading, spacing: 8) {
                    // Asset name and type
                    HStack {
                        Image(systemName: "cube.fill")
                            .foregroundColor(.blue)
                        Text(asset.name)
                            .font(.headline)
                        Spacer()
                        Text(asset.assetType)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(6)
                    }

                    // Serial number and technician
                    HStack(spacing: 16) {
                        Label(asset.serialNumber, systemImage: "number")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Label(asset.technicianName, systemImage: "person.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    // Description
                    if !asset.description.isEmpty {
                        Text(asset.description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }

                    // Coordinates and date
                    HStack {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                        Text(String(format: "%.4f, %.4f", asset.latitude, asset.longitude))
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text(asset.createdAt, style: .date)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    // ===== SEE ASSET LOCATION BUTTON =====
                    Button(action: {
                        viewModel.selectAsset(asset)
                        showMap = true
                    }) {
                        HStack {
                            Image(systemName: "map.fill")
                            Text("See Asset Location")
                                .fontWeight(.medium)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.insetGrouped)
    }
}
