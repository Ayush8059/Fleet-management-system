//
//  NotificationItem.swift
//  FMS
//
//  Notification model and centralized status enums for the FleetSync app.
//

import Foundation

// MARK: - Trip Status Enum (Canonical)

enum TripStatus: String, CaseIterable, Codable {
    case pending   = "Pending"
    case active    = "Active"
    case accepted  = "Accepted"
    case started   = "Started"
    case completed = "Completed"
    case rejected  = "Rejected"
    case declined  = "Declined"
}

// MARK: - Maintenance Task Status Enum

enum MaintenanceTaskStatus: String, CaseIterable, Codable {
    case pending    = "Pending"
    case inProgress = "In Progress"
    case completed  = "Completed"
    case rejected   = "Rejected"
}

// MARK: - Notification Type

enum NotificationType: String, Codable {

    // Fleet Manager Notifications
    case tripRejected = "Trip Rejected"
    case maintenanceRejected = "Maintenance Rejected"
    case maintenanceCompleted = "Maintenance Completed"
    case vehicleBreakdownReport = "Vehicle Breakdown Report"
    case tripDelayed = "Trip Delayed"
    case inspectionDueAlert = "Inspection Due Alert"

    // Driver Notifications
    case newTripAssigned = "New Trip Assigned"

    // Maintenance Notifications
    case newWorkOrderAssigned = "New Work Order Assigned"
    case newInspectionAssigned = "New Inspection Assigned"

    // Geofence Notifications
    case geofenceViolation = "Geofence Violation"

    // 🚨 ADD THIS
    case emergency = "Emergency Alert 🚨"
}

// MARK: - Notification Item Model

struct NotificationItem: Identifiable, Codable {
    var id: String = UUID().uuidString
    var type: NotificationType
    var title: String
    var message: String
    var recipientRole: String        // "fleetmanager", "driver", "maintenance"
    var recipientID: String          // user ID
    var relatedID: String            // trip or work order ID
    var isRead: Bool = false
    var createdAt: Date = Date()
}

// MARK: - Maintenance Assignment

struct MaintenanceAssignment: Identifiable, Codable {
    var id: String = UUID().uuidString
    var vehicleID: String
    var vehicleName: String
    var driverName: String?
    var assignedPersonnelID: String
    var assignedPersonnelName: String
    var priority: RequestPriority
    var status: MaintenanceTaskStatus
    var estimatedCompletionTime: String
    var issueDescription: String?
    var createdAt: Date = Date()
}

// MARK: - Maintenance Personnel

struct MaintenancePersonnel: Identifiable, Codable {
    var id: String
    var name: String
    var email: String
    var status: String              // "available", "busy"
    var assignedRequests: Int
    /// Display address (from Maps search / geocoding)
    var address: String?
    /// WGS84 coordinates for the maintenance base location
    var latitude: Double?
    var longitude: Double?
}

// MARK: - Geofence Region

struct GeofenceRegion: Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var latitude: Double
    var longitude: Double
    var radiusMeters: Double
}
