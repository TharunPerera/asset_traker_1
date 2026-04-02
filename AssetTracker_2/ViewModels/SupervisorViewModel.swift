
import Foundation
import Combine
import FirebaseFirestore
import CoreLocation

enum DrawingMode {
    case none
    case drawingPolygon
}

class SupervisorViewModel: ObservableObject {
    // Asset list
    @Published var assets: [Asset] = []

    // Selected asset for map
    @Published var selectedAsset: Asset?

    // Boundary drawing
    @Published var boundaries: [Boundary] = []
    @Published var polygonPoints: [CLLocationCoordinate2D] = []
    @Published var drawingMode: DrawingMode = .none
    @Published var circleRadius: Double = 200
    @Published var statusMessage = "Select an asset to view on map."
    @Published var showCircleSheet = false

    private let db = Firestore.firestore()
    private var supervisorUID = ""
    private var assetsListener: ListenerRegistration?
    private var boundaryListener: ListenerRegistration?

    init() {}

    func configure(uid: String) {
        guard supervisorUID.isEmpty else { return }
        supervisorUID = uid
        print("[SUP] Configured with UID: \(uid)")
        listenToAssets()
    }

    // MARK: - Listen to ALL assets (created by any technician)
    private func listenToAssets() {
        assetsListener = db.collection("assets")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("[SUP] Assets listen error: \(error.localizedDescription)")
                    return
                }

                guard let docs = snapshot?.documents else {
                    print("[SUP] No asset documents found")
                    return
                }

                print("[SUP] Got \(docs.count) asset document(s)")

                let parsed: [Asset] = docs.compactMap { doc in
                    let d = doc.data()
                    guard let name = d["name"] as? String,
                          let lat = d["latitude"] as? Double,
                          let lng = d["longitude"] as? Double else { return nil }

                    return Asset(
                        id: doc.documentID,
                        name: name,
                        assetType: d["assetType"] as? String ?? "",
                        serialNumber: d["serialNumber"] as? String ?? "",
                        description: d["description"] as? String ?? "",
                        latitude: lat,
                        longitude: lng,
                        technicianUID: d["technicianUID"] as? String ?? "",
                        technicianName: d["technicianName"] as? String ?? "",
                        createdAt: (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
                    )
                }

                DispatchQueue.main.async {
                    self?.assets = parsed
                }
            }
    }

    // MARK: - Select Asset and load its boundaries
    func selectAsset(_ asset: Asset) {
        selectedAsset = asset
        polygonPoints = []
        drawingMode = .none
        statusMessage = "Viewing: \(asset.name)"
        print("[SUP] Selected asset: \(asset.name) (id: \(asset.id))")
        listenToBoundaries(for: asset.id)
    }

    func deselectAsset() {
        selectedAsset = nil
        boundaries = []
        polygonPoints = []
        drawingMode = .none
        boundaryListener?.remove()
        statusMessage = "Select an asset to view on map."
    }

    private func listenToBoundaries(for assetId: String) {
        boundaryListener?.remove()
        print("[SUP] Listening for boundaries where assetId == \(assetId)")

        boundaryListener = db.collection("boundaries")
            .whereField("assetId", isEqualTo: assetId)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("[SUP] Boundaries listen error: \(error.localizedDescription)")
                    print("[SUP] You may need to create a Firestore index. Check the link above.")
                    return
                }

                guard let docs = snapshot?.documents else {
                    print("[SUP] No boundary documents")
                    return
                }

                print("[SUP] Got \(docs.count) boundary document(s)")

                let parsed: [Boundary] = docs.compactMap { doc in
                    let d = doc.data()
                    guard let typeRaw = d["type"] as? String,
                          let type = BoundaryType(rawValue: typeRaw),
                          let supUID = d["supervisorUID"] as? String else { return nil }

                    let createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
                    let aid = d["assetId"] as? String ?? ""

                    if type == .polygon {
                        guard let raw = d["coordinates"] as? [[String: Double]] else { return nil }
                        let coords = raw.map { BoundaryCoordinate(lat: $0["lat"] ?? 0, lng: $0["lng"] ?? 0) }
                        return Boundary(id: doc.documentID, type: .polygon, coordinates: coords,
                                        centerLat: nil, centerLng: nil, radius: nil,
                                        supervisorUID: supUID, assetId: aid, createdAt: createdAt)
                    } else {
                        return Boundary(id: doc.documentID, type: .circle, coordinates: nil,
                                        centerLat: d["centerLat"] as? Double,
                                        centerLng: d["centerLng"] as? Double,
                                        radius: d["radius"] as? Double,
                                        supervisorUID: supUID, assetId: aid, createdAt: createdAt)
                    }
                }

                DispatchQueue.main.async {
                    self?.boundaries = parsed
                    print("[SUP] Boundaries updated: \(parsed.count) boundary(s)")
                }
            }
    }

    // MARK: - Polygon Drawing
    func startPolygonDrawing() {
        drawingMode = .drawingPolygon
        polygonPoints = []
        statusMessage = "Tap on the map to add boundary points."
        print("[SUP] Polygon drawing STARTED. drawingMode = .drawingPolygon")
    }

    func addPolygonPoint(_ coord: CLLocationCoordinate2D) {
        guard drawingMode == .drawingPolygon else {
            print("[SUP] addPolygonPoint called but drawingMode = \(drawingMode). Ignoring.")
            return
        }
        polygonPoints.append(coord)
        statusMessage = "\(polygonPoints.count) point(s) added. Tap Finish when done."
        print("[SUP] Added polygon point #\(polygonPoints.count): \(coord.latitude), \(coord.longitude)")
    }

    func finishPolygon() {
        guard polygonPoints.count >= 3 else {
            statusMessage = "Need at least 3 points for a polygon."
            return
        }

        guard let asset = selectedAsset else {
            statusMessage = "No asset selected."
            return
        }

        let coords = polygonPoints.map { ["lat": $0.latitude, "lng": $0.longitude] }

        let data: [String: Any] = [
            "type": BoundaryType.polygon.rawValue,
            "coordinates": coords,
            "supervisorUID": supervisorUID,
            "assetId": asset.id,
            "createdAt": Timestamp(date: Date())
        ]

        print("[SUP] Saving polygon with \(polygonPoints.count) points for asset \(asset.id)")

        db.collection("boundaries").addDocument(data: data) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    print("[SUP] Polygon save error: \(error.localizedDescription)")
                    self?.statusMessage = "Error: \(error.localizedDescription)"
                } else {
                    print("[SUP] Polygon saved successfully!")
                    self?.statusMessage = "Polygon boundary saved!"
                }
            }
        }

        polygonPoints = []
        drawingMode = .none
    }

    func cancelDrawing() {
        polygonPoints = []
        drawingMode = .none
        statusMessage = "Drawing cancelled."
        print("[SUP] Drawing cancelled")
    }

    // MARK: - Circle Boundary
    func createCircleBoundary() {
        guard let asset = selectedAsset else {
            statusMessage = "No asset selected."
            return
        }

        let data: [String: Any] = [
            "type": BoundaryType.circle.rawValue,
            "centerLat": asset.latitude,
            "centerLng": asset.longitude,
            "radius": circleRadius,
            "supervisorUID": supervisorUID,
            "assetId": asset.id,
            "createdAt": Timestamp(date: Date())
        ]

        print("[SUP] Saving circle boundary: center=\(asset.latitude),\(asset.longitude) radius=\(circleRadius)m for asset \(asset.id)")

        db.collection("boundaries").addDocument(data: data) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    print("[SUP] Circle save error: \(error.localizedDescription)")
                    self?.statusMessage = "Error: \(error.localizedDescription)"
                } else {
                    print("[SUP] Circle boundary saved successfully!")
                    self?.statusMessage = "Circle boundary (\(Int(self?.circleRadius ?? 0))m) saved!"
                }
                self?.showCircleSheet = false
            }
        }
    }

    // MARK: - Clear All Boundaries for Current Asset
    func clearBoundaries() {
        guard let asset = selectedAsset else { return }

        print("[SUP] Clearing all boundaries for asset \(asset.id)")

        db.collection("boundaries")
            .whereField("assetId", isEqualTo: asset.id)
            .getDocuments { [weak self] snap, _ in
                let count = snap?.documents.count ?? 0
                snap?.documents.forEach { doc in
                    self?.db.collection("boundaries").document(doc.documentID).delete()
                }
                DispatchQueue.main.async {
                    print("[SUP] Deleted \(count) boundary document(s)")
                    self?.statusMessage = "All boundaries cleared for \(asset.name)."
                }
            }
    }

    deinit {
        assetsListener?.remove()
        boundaryListener?.remove()
    }
}
