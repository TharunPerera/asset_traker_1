//
//  CreateAssetView.swift
//  AssetTracker_2
//
//  Created by COBSC242-045 on 2026-03-30.
//

import SwiftUI
import MapKit

struct CreateAssetView: View {
    @ObservedObject var viewModel: TechnicianViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showLocationPicker = false

    var body: some View {
        NavigationView {
            Form {
                // MARK: - Asset Information
                Section("Asset Information") {
                    HStack {
                        Image(systemName: "cube.fill")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        TextField("Asset Name *", text: $viewModel.assetName)
                    }

                    HStack {
                        Image(systemName: "tag.fill")
                            .foregroundColor(.orange)
                            .frame(width: 24)
                        TextField("Asset Type *", text: $viewModel.assetType)
                    }

                    HStack {
                        Image(systemName: "number")
                            .foregroundColor(.purple)
                            .frame(width: 24)
                        TextField("Serial Number *", text: $viewModel.serialNumber)
                    }

                    HStack(alignment: .top) {
                        Image(systemName: "doc.text.fill")
                            .foregroundColor(.green)
                            .frame(width: 24)
                            .padding(.top, 8)
                        TextField("Description (optional)", text: $viewModel.assetDescription, axis: .vertical)
                            .lineLimit(3...6)
                    }
                }

                // MARK: - Asset Location
                Section("Asset Location") {
                    // Option 1: Use Current Location
                    Button(action: {
                        viewModel.useCurrentLocation = true
                        viewModel.selectedLocation = nil
                    }) {
                        HStack {
                            Image(systemName: viewModel.useCurrentLocation ? "largecircle.fill.circle" : "circle")
                                .foregroundColor(.blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Use Current Location")
                                    .foregroundColor(.primary)
                                if let loc = viewModel.locationManager.location {
                                    Text(String(format: "%.4f, %.4f", loc.coordinate.latitude, loc.coordinate.longitude))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Waiting for GPS...")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                }
                            }
                            Spacer()
                            if viewModel.useCurrentLocation {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                        }
                    }

                    // Option 2: Select on Map
                    Button(action: {
                        viewModel.useCurrentLocation = false
                        showLocationPicker = true
                    }) {
                        HStack {
                            Image(systemName: !viewModel.useCurrentLocation ? "largecircle.fill.circle" : "circle")
                                .foregroundColor(.blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Select on Map")
                                    .foregroundColor(.primary)
                                if let sel = viewModel.selectedLocation {
                                    Text(String(format: "%.4f, %.4f", sel.latitude, sel.longitude))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                } else if !viewModel.useCurrentLocation {
                                    Text("Tap to pick location on map")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                }
                            }
                            Spacer()
                            if !viewModel.useCurrentLocation && viewModel.selectedLocation != nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                        }
                    }

                    // Mini map preview showing chosen location
                    if let coord = viewModel.resolvedLocation {
                        AssetLocationPreview(coordinate: coord)
                            .frame(height: 150)
                            .cornerRadius(10)
                            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    }
                }

                // MARK: - Status Message
                if !viewModel.statusMessage.isEmpty {
                    Section {
                        Text(viewModel.statusMessage)
                            .font(.caption)
                            .foregroundColor(viewModel.showSuccess ? .green : .red)
                    }
                }

                // MARK: - Submit Button
                Section {
                    Button(action: {
                        viewModel.createAsset()
                    }) {
                        HStack {
                            if viewModel.isSaving {
                                ProgressView()
                                    .padding(.trailing, 4)
                            }
                            Text(viewModel.isSaving ? "Saving..." : "Create Asset")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(!viewModel.isFormValid || viewModel.resolvedLocation == nil || viewModel.isSaving)
                    .foregroundColor(viewModel.isFormValid && viewModel.resolvedLocation != nil ? .blue : .gray)
                }
            }
            .navigationTitle("Create Asset")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showLocationPicker) {
                AssetLocationPickerView(selectedLocation: $viewModel.selectedLocation)
            }
            .onChange(of: viewModel.showSuccess) { success in
                if success {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        viewModel.showSuccess = false
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Mini Map Preview (non-interactive)
struct AssetLocationPreview: UIViewRepresentable {
    let coordinate: CLLocationCoordinate2D

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.isScrollEnabled = false
        map.isZoomEnabled = false
        map.isUserInteractionEnabled = false
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        map.removeAnnotations(map.annotations)
        let pin = MKPointAnnotation()
        pin.coordinate = coordinate
        pin.title = "Asset Location"
        map.addAnnotation(pin)
        map.setRegion(
            MKCoordinateRegion(center: coordinate, latitudinalMeters: 500, longitudinalMeters: 500),
            animated: false
        )
    }
}

