


import Foundation
import Combine
import FirebaseFirestore
import CoreLocation

class TechnicianViewModel: ObservableObject {
    // Asset form fields
    @Published var assetName = ""
    @Published var assetType = ""
    @Published var serialNumber = ""
    @Published var assetDescription = ""

    // Location
    @Published var selectedLocation: CLLocationCoordinate2D?
    @Published var useCurrentLocation = true

    // State
    @Published var isSaving = false
    @Published var statusMessage = ""
    @Published var showSuccess = false
    @Published var myAssets: [Asset] = []

    let locationManager = LocationManager()
    private let db = Firestore.firestore()
    private var technicianUID = ""
    private var technicianName = ""
    private var cancellables = Set<AnyCancellable>()
    private var assetsListener: ListenerRegistration?

    init() {}

    func configure(uid: String, name: String) {
        guard technicianUID.isEmpty else { return }
        technicianUID = uid
        technicianName = name
        locationManager.requestPermission()
        locationManager.startUpdating()
        listenToMyAssets()
    }

    // MARK: - Listen to this technician's assets
    private func listenToMyAssets() {
        assetsListener = db.collection("assets")
            .whereField("technicianUID", isEqualTo: technicianUID)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let docs = snapshot?.documents else {
                    print("[TECH] Error fetching assets: \(error?.localizedDescription ?? "unknown")")
                    return
                }

                let assets: [Asset] = docs.compactMap { doc in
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
                    self?.myAssets = assets
                }
            }
    }

    // MARK: - Validation
    var isFormValid: Bool {
        !assetName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !assetType.trimmingCharacters(in: .whitespaces).isEmpty &&
        !serialNumber.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var resolvedLocation: CLLocationCoordinate2D? {
        if useCurrentLocation {
            return locationManager.location?.coordinate
        } else {
            return selectedLocation
        }
    }

    // MARK: - Create Asset
    func createAsset() {
        guard isFormValid else {
            statusMessage = "Please fill in all required fields."
            return
        }

        guard let location = resolvedLocation else {
            statusMessage = "No location available. Please enable location or pick on map."
            return
        }

        isSaving = true
        statusMessage = ""

        let data: [String: Any] = [
            "name": assetName.trimmingCharacters(in: .whitespaces),
            "assetType": assetType.trimmingCharacters(in: .whitespaces),
            "serialNumber": serialNumber.trimmingCharacters(in: .whitespaces),
            "description": assetDescription.trimmingCharacters(in: .whitespaces),
            "latitude": location.latitude,
            "longitude": location.longitude,
            "technicianUID": technicianUID,
            "technicianName": technicianName,
            "createdAt": Timestamp(date: Date())
        ]

        db.collection("assets").addDocument(data: data) { [weak self] error in
            DispatchQueue.main.async {
                self?.isSaving = false
                if let error = error {
                    self?.statusMessage = "Error: \(error.localizedDescription)"
                } else {
                    self?.statusMessage = "Asset created successfully!"
                    self?.showSuccess = true
                    self?.resetForm()
                }
            }
        }
    }

    // MARK: - Reset Form
    func resetForm() {
        assetName = ""
        assetType = ""
        serialNumber = ""
        assetDescription = ""
        selectedLocation = nil
        useCurrentLocation = true
    }

    // MARK: - Delete Asset
    func deleteAsset(_ asset: Asset) {
        db.collection("assets").document(asset.id).delete { error in
            if let error = error {
                print("[TECH] Delete error: \(error.localizedDescription)")
            }
        }
    }

    deinit {
        assetsListener?.remove()
        locationManager.stopUpdating()
    }
}
