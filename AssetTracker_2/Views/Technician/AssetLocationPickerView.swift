//
//  AssetLocationPickerView.swift
//  AssetTracker_2
//
//  Created by COBSC242-045 on 2026-03-30.
//

import SwiftUI
import MapKit

struct AssetLocationPickerView: View {
    @Binding var selectedLocation: CLLocationCoordinate2D?
    @Environment(\.dismiss) private var dismiss
    @StateObject private var locationManager = LocationManager()

    // Default to Sri Lanka center
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 7.8731, longitude: 80.7718),
        span: MKCoordinateSpan(latitudeDelta: 2.5, longitudeDelta: 2.5)
    )

    @State private var pin: CLLocationCoordinate2D?

    var body: some View {
        NavigationView {
            ZStack(alignment: .bottom) {
                // Map with tap to place pin
                LocationPickerMapView(
                    region: $region,
                    pin: $pin,
                    onTap: { coord in
                        pin = coord
                    }
                )
                .ignoresSafeArea()

                // Bottom controls
                VStack(spacing: 0) {
                    // Show selected coordinates
                    if let p = pin {
                        HStack {
                            Image(systemName: "mappin.circle.fill")
                                .foregroundColor(.red)
                            Text(String(format: "%.4f, %.4f", p.latitude, p.longitude))
                                .font(.caption)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.regularMaterial)
                    }

                    HStack(spacing: 12) {
                        // Go to my current location
                        Button(action: {
                            if let loc = locationManager.location?.coordinate {
                                pin = loc
                                region.center = loc
                                region.span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                            }
                        }) {
                            Label("My Location", systemImage: "location.fill")
                                .frame(maxWidth: .infinity)
                                .padding(12)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(10)
                        }

                        // Confirm selection
                        Button(action: {
                            if let p = pin {
                                selectedLocation = p
                                dismiss()
                            }
                        }) {
                            Label("Confirm", systemImage: "checkmark.circle.fill")
                                .frame(maxWidth: .infinity)
                                .padding(12)
                                .background(pin != nil ? Color.green.opacity(0.1) : Color.gray.opacity(0.1))
                                .foregroundColor(pin != nil ? .green : .gray)
                                .cornerRadius(10)
                        }
                        .disabled(pin == nil)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.regularMaterial)
                }
            }
            .navigationTitle("Pick Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear {
            locationManager.requestPermission()
            locationManager.startUpdating()

            // If already had a selection, show it
            if let existing = selectedLocation {
                pin = existing
                region.center = existing
                region.span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            }
        }
    }
}

// MARK: - UIKit Map with Tap Gesture for Location Picking
struct LocationPickerMapView: UIViewRepresentable {
    @Binding var region: MKCoordinateRegion
    @Binding var pin: CLLocationCoordinate2D?
    var onTap: (CLLocationCoordinate2D) -> Void

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.setRegion(region, animated: false)

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        mapView.addGestureRecognizer(tap)

        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        mapView.removeAnnotations(mapView.annotations.filter { !($0 is MKUserLocation) })

        if let pin = pin {
            let annotation = MKPointAnnotation()
            annotation.coordinate = pin
            annotation.title = "Asset Location"
            mapView.addAnnotation(annotation)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: LocationPickerMapView

        init(_ parent: LocationPickerMapView) {
            self.parent = parent
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let mapView = gesture.view as? MKMapView else { return }
            let point = gesture.location(in: mapView)
            let coord = mapView.convert(point, toCoordinateFrom: mapView)
            parent.onTap(coord)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation { return nil }

            let view = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: "pin")
            view.markerTintColor = .systemRed
            view.glyphImage = UIImage(systemName: "mappin.circle.fill")
            view.canShowCallout = true
            return view
        }
    }
}
