


import Foundation

enum BoundaryType: String, Codable {
    case polygon
    case circle
}

struct BoundaryCoordinate: Codable {
    let lat: Double
    let lng: Double
}

struct Boundary: Identifiable {
    let id: String
    let type: BoundaryType
    let coordinates: [BoundaryCoordinate]?
    let centerLat: Double?
    let centerLng: Double?
    let radius: Double?
    let supervisorUID: String
    let assetId: String
    let createdAt: Date
}
