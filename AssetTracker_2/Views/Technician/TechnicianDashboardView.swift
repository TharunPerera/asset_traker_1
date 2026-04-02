

import SwiftUI
import FirebaseAuth

struct TechnicianDashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = TechnicianViewModel()
    @State private var showCreateAsset = false
    @State private var showLogoutAlert = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if viewModel.myAssets.isEmpty {
                    emptyState
                } else {
                    assetList
                }
            }
            .navigationTitle("My Assets")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Logout") { showLogoutAlert = true }
                        .foregroundColor(.red)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showCreateAsset = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showCreateAsset) {
                CreateAssetView(viewModel: viewModel)
            }
            .alert("Sign Out", isPresented: $showLogoutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Sign Out", role: .destructive) { authViewModel.logout() }
            } message: {
                Text("Are you sure you want to sign out?")
            }
        }
        .onAppear {
            if let user = authViewModel.appUser {
                viewModel.configure(uid: user.uid, name: user.username)
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "cube.box")
                .font(.system(size: 64))
                .foregroundColor(.gray.opacity(0.4))
            Text("No Assets Created Yet")
                .font(.title2.weight(.semibold))
                .foregroundColor(.secondary)
            Text("Tap + to create your first asset")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Button(action: { showCreateAsset = true }) {
                Label("Create Asset", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            Spacer()
        }
    }

    // MARK: - Asset List
    private var assetList: some View {
        List {
            ForEach(viewModel.myAssets) { asset in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "cube.fill")
                            .foregroundColor(.blue)
                        Text(asset.name)
                            .font(.headline)
                    }

                    HStack(spacing: 16) {
                        Label(asset.assetType, systemImage: "tag.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Label(asset.serialNumber, systemImage: "number")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    if !asset.description.isEmpty {
                        Text(asset.description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }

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
                }
                .padding(.vertical, 4)
            }
            .onDelete { indexSet in
                indexSet.forEach { i in
                    viewModel.deleteAsset(viewModel.myAssets[i])
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
