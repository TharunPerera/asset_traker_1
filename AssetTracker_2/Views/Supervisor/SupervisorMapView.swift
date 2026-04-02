


import SwiftUI

struct SupervisorMapView: View {
    @ObservedObject var viewModel: SupervisorViewModel
    @Binding var isPresented: Bool
    @State private var showClearAlert = false

    var body: some View {
        NavigationView {
            ZStack(alignment: .bottom) {
                // Full screen map
                MapViewWrapper(
                    assetLocation: viewModel.selectedAsset?.coordinate,
                    boundaries: viewModel.boundaries,
                    polygonPoints: viewModel.polygonPoints,
                    isDrawingPolygon: viewModel.drawingMode == .drawingPolygon,
                    onTap: viewModel.addPolygonPoint
                )
                .ignoresSafeArea()

                // Bottom controls overlay
                VStack(spacing: 0) {
                    // Status bar
                    HStack(spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.blue)
                        Text(viewModel.statusMessage)
                            .font(.caption)
                        Spacer()
                        if !viewModel.boundaries.isEmpty {
                            Text("\(viewModel.boundaries.count) boundary(s)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(.regularMaterial)

                    Divider()

                    // Tool buttons
                    if viewModel.drawingMode == .drawingPolygon {
                        polygonControls
                    } else {
                        normalControls
                    }
                }
            }
            .navigationTitle(viewModel.selectedAsset?.name ?? "Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        viewModel.deselectAsset()
                        isPresented = false
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                    }
                }
            }
            .alert("Clear All Boundaries", isPresented: $showClearAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Clear All", role: .destructive) { viewModel.clearBoundaries() }
            } message: {
                Text("This will delete all boundaries for this asset.")
            }
            .sheet(isPresented: $viewModel.showCircleSheet) {
                CircleBoundarySheet(viewModel: viewModel)
            }
        }
    }

    // MARK: - Polygon Drawing Controls
    private var polygonControls: some View {
        HStack(spacing: 12) {
            Button(action: viewModel.cancelDrawing) {
                Label("Cancel", systemImage: "xmark.circle")
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(Color.red.opacity(0.1))
                    .foregroundColor(.red)
                    .cornerRadius(10)
            }

            Button(action: viewModel.finishPolygon) {
                Label("Finish (\(viewModel.polygonPoints.count) pts)", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(
                        viewModel.polygonPoints.count >= 3
                            ? Color.blue.opacity(0.1)
                            : Color.gray.opacity(0.1)
                    )
                    .foregroundColor(
                        viewModel.polygonPoints.count >= 3 ? .blue : .gray
                    )
                    .cornerRadius(10)
            }
            .disabled(viewModel.polygonPoints.count < 3)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }

    // MARK: - Normal Controls (Draw Polygon, Circle, Clear)
    private var normalControls: some View {
        HStack(spacing: 10) {
            toolButton(title: "Draw\nPolygon", icon: "pentagon", color: .blue, disabled: false) {
                viewModel.startPolygonDrawing()
            }

            toolButton(title: "Circle\nBoundary", icon: "circle", color: .green, disabled: viewModel.selectedAsset == nil) {
                viewModel.showCircleSheet = true
            }

            toolButton(title: "Clear\nAll", icon: "trash", color: .red, disabled: viewModel.boundaries.isEmpty) {
                showClearAlert = true
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }

    private func toolButton(title: String, icon: String, color: Color, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3)
                Text(title)
                    .font(.caption2)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(12)
            .background(color.opacity(disabled ? 0.05 : 0.1))
            .foregroundColor(disabled ? .gray : color)
            .cornerRadius(10)
        }
        .disabled(disabled)
    }
}
