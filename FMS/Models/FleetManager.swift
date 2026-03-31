//
//  FleetManager.swift
//  FMS
//
//  Created by Krish Kumar on 18/03/26.
//

import Foundation
import Firebase

// MARK: - User Model
struct User: Identifiable, Codable {
  var id: String
  var email: String
  var isDriver: Bool
  var name: String?
  var phone: String?
}

// MARK: - Vehicle Type Enum
enum VehicleType: String, CaseIterable, Codable {
  case car = "Car"
  case miniTruck = "Mini Truck"
  case truck = "Truck"
}

// MARK: - Vehicle Model
struct Vehicle: Identifiable, Codable {
  var id: UUID = UUID()
  var vehicleName: String
  var year: Int
  var vehicleType: VehicleType
  var totalTrips: String
  var status: VehicleStatus = .available
  var vin: String
  var rcExpiryDate: Date
  var pollutionExpiryDate: Date
  var insuranceExpiryDate: Date
  var permitExpiryDate: Date
  var chassisNumber: Int
  var engineNumber: Int
  var lastMaintenanceKm: Int = 0
}

enum VehicleStatus: String, Codable {
    case available = "available"
    case inMaintenance = "in Maintenance"
    case onTrip = "on Trip"
}


struct Trip: Identifiable, Codable, Equatable {
  var id: UUID = UUID()
  var startLocation: String
  var endLocation: String
  var vehicleType: VehicleType
  var vehicleID: String
  var eta: String
  var distance: String
  var startDate: Date
  var endDate: Date
  var driver: String
  var status: String = "Pending" // ✅ New field to track trip status
  
  // Inspection Tracking (Pre & Post)
  var inspectionStatus: String?
  var assignedMaintenanceId: String?
  var preInspectionId: String?
  var postInspectionId: String?
  
  // Real-time tracking
  var currentLat: Double?
  var currentLng: Double?
  
  // Route metrics (DEV-116)
  var selectedRouteDistanceKm: Double?
  var selectedRouteFuelEstimateL: Double?
  var selectedRouteDurationMin: Double?
  /// Exact route geometry selected by driver, stored as [[lat, lng], ...]
  var selectedRoutePath: [[Double]]?
//  var driverName: String = ""
}

// MARK: - Inspection Models (Pre & Post Trip)
struct ChecklistItem: Codable {
    var item: String
    var status: String // "ok" | "issue"
}

struct Inspection: Identifiable, Codable {
    var id: String = UUID().uuidString
    var tripId: String
    var vehicleId: String
    var vehicleName: String?
    var driverName: String?
    var type: String // "pre" | "post"
    var assignedTo: String // maintenanceId
    var status: String // "pending" | "in_progress" | "approved" | "rejected"
    var checklist: [ChecklistItem] = []
    var notes: String = ""
    var createdAt: Date = Date()
    var completedAt: Date?
}

// MARK: - Fuel Log Model (DEV-112)
struct FuelLog: Identifiable, Codable {
    var id: String = UUID().uuidString
    var tripID: String
    var vehicleID: String
    var driverID: String
    var distanceKm: Double
    var fuelUsedL: Double
    var expectedFuelL: Double
    var costINR: Double
    var timestamp: Date = Date()
}

// MARK: - Odometer Reading Model
struct OdometerReading: Identifiable, Codable {
    var id: String = UUID().uuidString
    var vehicleID: String
    var driverID: String
    var readingKm: Int
    var timestamp: Date = Date()
}

// MARK: - Maintenance Models

enum RequestPriority: String, CaseIterable, Codable {
    case high   = "High"
    case medium = "Medium"
    case low    = "Low"
}

enum WorkOrderStatus: String, CaseIterable, Codable {
    case active      = "Active"
    case inProgress  = "In Progress"
    case inspection  = "Inspection"
    case completed   = "Completed"
}

enum ScheduledStatus: String, CaseIterable, Codable {
    case upcoming  = "Upcoming"
    case pending = "Pending"
    case completed = "Completed"
}

struct WorkOrder: Identifiable, Codable {
    var id: String = UUID().uuidString
    var vehicleID: String
    var vehicleName:String
    var issueSummary: String
    var priority: RequestPriority
    var status: WorkOrderStatus
    var assignedPersonnelID: String
    var createdAt: Date = Date()
    
    // Report Fields
    var repairNotes: String?
    var completedAt: Date?
    var beforePhotoUrl: String?
    var afterPhotoUrl: String?
    var causeIdentified: Bool?
    var partsChecked: Bool?
    
    // Transient Images (for session-based display in reports)
    var beforeImage: UIImage?
    var afterImage: UIImage?
    
    enum CodingKeys: String, CodingKey {
        case id, vehicleID, vehicleName, issueSummary, priority, status, assignedPersonnelID, createdAt
        case repairNotes, completedAt, beforePhotoUrl, afterPhotoUrl, causeIdentified, partsChecked
    }
}

struct ScheduledService: Identifiable, Codable {
    var id: String = UUID().uuidString
    var vehicleID: String
    var serviceType: String
    var scheduledDate: Date
    var status: ScheduledStatus
    var createdAt: Date = Date()
}

struct MaintenanceRequestModel: Identifiable, Codable {
    var id: String
    var vehicleID: String
    var vehicleName: String
    var dueDate: Date
    var status: String
    var serviceType: String
    var issueDescription: String
    var maintenanceType: String
    var priority: String
    var reportedBy: String
    var reportedById: String
    var reportedAt: Date
    var partsAvailabilityConfirmed: Bool
    var causeIdentified: Bool
    var imageData: Data? // For local/UI use
}

struct SystemMaintenanceRequest: Identifiable, Codable {
    var id: String = UUID().uuidString
    var vehicleID: String
    var vehicleName:String
    var driverName: String
    var issueDescription: String
    var priority: RequestPriority
    var timeReported: Date = Date()
}
