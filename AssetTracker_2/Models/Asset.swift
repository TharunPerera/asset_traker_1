//
//  Asset.swift
//  AssetTracker_2
//
//  Created by COBSC242-045 on 2026-03-30.
//

import Foundation
import CoreLocation

struct Asset: Identifiable {
    let id: String
    let name: String
    let assetType: String
    let serialNumber: String
    let description: String
    let latitude: Double
    let longitude: Double
    let technicianUID: String
    let technicianName: String
    let createdAt: Date

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
