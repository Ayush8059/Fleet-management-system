//
//  Driver.swift
//  FMS
//
//  Created by Krish Kumar on 18/03/26.
//

import Foundation

enum DriverStatus: String, Codable {
    case available
    case unavailable
    case on_trip
}

struct Driver: Identifiable,Codable {
    var id: String
    var name: String
    var age: String // Change from Int to String for text field binding
    var address: String
    var mobileNumber: String
    var driverStatus: DriverStatus
    var email: String
    var licenseID: String
    var vehicleType: [VehicleType]
    var totalTrips: Int = 0
    var completedTrips: Int = 0
    var experienceInYears: Int
    var istanceTraveled: String
    
    
    func toDictionary() -> [String: Any] {
        return [
            "id": id,
            "name": name,
            "age": age,
            "mobileNumber": mobileNumber,
            "email": email,
            "licenseID": licenseID,
            "vehicleType": vehicleType, // ✅ Ensure Firestore stores `[String]`
            "totalTrips": totalTrips
        ]
    }
 
    
}
