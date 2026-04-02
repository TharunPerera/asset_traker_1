

import SwiftUI
import MapKit

// MARK: - Custom Annotation for Asset Location
class AssetAnnotation: NSObject, MKAnnotation {
    dynamic var coordinate: CLLocationCoordinate2D
    var title: String? = "Asset Location"

    init(coordinate: CLLocationCoordinate2D) {
        self.coordinate = coordinate
    }
}

// MARK: - Custom Annotation for Polygon Points
class PolygonPointAnnotation: NSObject, MKAnnotation {
    dynamic var coordinate: CLLocationCoordinate2D
    var title: String?

    init(coordinate: CLLocationCoordinate2D, index: Int) {
        self.coordinate = coordinate
        self.title = "#\(index + 1)"
    }
}

// MARK: - MapViewWrapper (UIViewRepresentable)
struct MapViewWrapper: UIViewRepresentable {
    var assetLocation: CLLocationCoordinate2D?
    var boundaries: [Boundary]
    var polygonPoints: [CLLocationCoordinate2D]
    var isDrawingPolygon: Bool
    var onTap: (CLLocationCoordinate2D) -> Void

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = false
        mapView.mapType = .standard

        // ===== DEFAULT TO SRI LANKA =====
        let sriLankaCenter = CLLocationCoordinate2D(latitude: 7.8731, longitude: 80.7718)
        let sriLankaRegion = MKCoordinateRegion(
            center: sriLankaCenter,
            latitudinalMeters: 300_000,
            longitudinalMeters: 300_000
        )
        mapView.setRegion(sriLankaRegion, animated: false)

        // Tap gesture for polygon drawing
        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        tap.numberOfTapsRequired = 1
        mapView.addGestureRecognizer(tap)

        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        // =====================================================
        // CRITICAL FIX: Update coordinator's parent reference
        // Without this, the coordinator keeps STALE values of
        // isDrawingPolygon, onTap, boundaries, etc.
        // This is why tapping the map did nothing before.
        // =====================================================
        context.coordinator.parent = self

        updateAnnotations(on: mapView, coordinator: context.coordinator)
        updateOverlays(on: mapView)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Update Annotations
    private func updateAnnotations(on mapView: MKMapView, coordinator: Coordinator) {
        mapView.removeAnnotations(mapView.annotations.filter { !($0 is MKUserLocation) })

        // Asset location pin (red)
        if let loc = assetLocation {
            let pin = AssetAnnotation(coordinate: loc)
            mapView.addAnnotation(pin)

            // Zoom to asset location the first time
            if !coordinator.didCentre {
                mapView.setRegion(
                    MKCoordinateRegion(center: loc, latitudinalMeters: 1000, longitudinalMeters: 1000),
                    animated: true
                )
                coordinator.didCentre = true
            }
        }

        // Polygon drawing point pins (orange)
        for (i, pt) in polygonPoints.enumerated() {
            mapView.addAnnotation(PolygonPointAnnotation(coordinate: pt, index: i))
        }
    }

    // MARK: - Update Overlays (boundaries + drawing preview)
    private func updateOverlays(on mapView: MKMapView) {
        mapView.removeOverlays(mapView.overlays)

        // Drawing-in-progress polyline (dashed orange)
        if polygonPoints.count >= 2 {
            var pts = polygonPoints
            if polygonPoints.count >= 3 {
                pts.append(polygonPoints[0]) // Close the shape preview
            }
            mapView.addOverlay(MKPolyline(coordinates: pts, count: pts.count), level: .aboveRoads)
        }

        // Saved boundaries
        for boundary in boundaries {
            switch boundary.type {
            case .polygon:
                if let coords = boundary.coordinates {
                    var cl = coords.map {
                        CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lng)
                    }
                    mapView.addOverlay(MKPolygon(coordinates: &cl, count: cl.count), level: .aboveRoads)
                }
            case .circle:
                if let lat = boundary.centerLat,
                   let lng = boundary.centerLng,
                   let r = boundary.radius {
                    mapView.addOverlay(
                        MKCircle(
                            center: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                            radius: r
                        ),
                        level: .aboveRoads
                    )
                }
            }
        }
    }

    // MARK: - Coordinator (delegate + tap handler)
    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: MapViewWrapper  // ← Updated every time updateUIView runs
        var didCentre = false

        init(_ parent: MapViewWrapper) {
            self.parent = parent
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            // parent.isDrawingPolygon now reflects CURRENT state
            print("[MAP] Tap detected. isDrawingPolygon = \(parent.isDrawingPolygon)")

            guard parent.isDrawingPolygon,
                  let mapView = gesture.view as? MKMapView else { return }

            let pt = gesture.location(in: mapView)
            let coord = mapView.convert(pt, toCoordinateFrom: mapView)
            print("[MAP] Adding point: \(coord.latitude), \(coord.longitude)")
            parent.onTap(coord)
        }

        // Overlay renderers
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let pl = overlay as? MKPolyline {
                let r = MKPolylineRenderer(polyline: pl)
                r.strokeColor = UIColor.systemOrange
                r.lineWidth = 2.5
                r.lineDashPattern = [6, 4]
                return r
            }
            if let pg = overlay as? MKPolygon {
                let r = MKPolygonRenderer(polygon: pg)
                r.fillColor = UIColor.systemBlue.withAlphaComponent(0.15)
                r.strokeColor = UIColor.systemBlue
                r.lineWidth = 2.5
                return r
            }
            if let ci = overlay as? MKCircle {
                let r = MKCircleRenderer(circle: ci)
                r.fillColor = UIColor.systemGreen.withAlphaComponent(0.15)
                r.strokeColor = UIColor.systemGreen
                r.lineWidth = 2.5
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        // Annotation views
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation { return nil }

            if let asset = annotation as? AssetAnnotation {
                let v = MKMarkerAnnotationView(annotation: asset, reuseIdentifier: "asset")
                v.markerTintColor = .systemRed
                v.glyphImage = UIImage(systemName: "mappin.circle.fill")
                v.titleVisibility = .visible
                v.canShowCallout = true
                return v
            }

            if let pt = annotation as? PolygonPointAnnotation {
                let v = MKMarkerAnnotationView(annotation: pt, reuseIdentifier: "polygonPt")
                v.markerTintColor = .systemOrange
                v.glyphText = pt.title
                v.displayPriority = .defaultLow
                return v
            }

            return nil
        }
    }
}
