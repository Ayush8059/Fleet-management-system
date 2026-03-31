import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationManager()

    private let manager = CLLocationManager()

    @Published var currentLocation: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var didEnterGeofence = false          // fires when driver reaches destination
    @Published var heading: CLHeading?

    // Geofence callback
    var onGeofenceEntered: (() -> Void)?

    private override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 5          // update every 5 m
        manager.allowsBackgroundLocationUpdates = false
        manager.activityType = .automotiveNavigation
    }

    // MARK: - Permissions

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    // MARK: - Tracking

    func startTracking() {
        requestPermission()
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }

    func stopTracking() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    // MARK: - Geofence

    /// Registers a circular geofence around the trip destination.
    func startMonitoringDestination(coordinate: CLLocationCoordinate2D, radius: CLLocationDistance = 200, identifier: String = "tripDestination") {
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else {
            // print("⚠️ Geofence monitoring not available on this device")
            return
        }

        let region = CLCircularRegion(center: coordinate, radius: radius, identifier: identifier)
        region.notifyOnEntry = true
        region.notifyOnExit = false

        manager.startMonitoring(for: region)
        // print("📍 Geofence registered: \(identifier) at (\(coordinate.latitude), \(coordinate.longitude)) r=\(radius)m")
    }

    func stopMonitoring() {
        for region in manager.monitoredRegions {
            manager.stopMonitoring(for: region)
        }
        didEnterGeofence = false
        // print("📍 All geofences cleared")
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.last

        // Manual distance check as a fallback for geofencing
        if let loc = locations.last {
            for region in manager.monitoredRegions {
                if let circular = region as? CLCircularRegion {
                    let dest = CLLocation(latitude: circular.center.latitude, longitude: circular.center.longitude)
                    let distance = loc.distance(from: dest)
                    if distance <= circular.radius && !didEnterGeofence {
                        didEnterGeofence = true
                        onGeofenceEntered?()
                        // print("📍 Manual geofence trigger — distance: \(Int(distance))m")
                    }
                }
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard !didEnterGeofence else { return }
        didEnterGeofence = true
        onGeofenceEntered?()
        // print("📍 Entered geofence region: \(region.identifier)")
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        authorizationStatus = status
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        // print("❌ Geofence monitoring failed: \(error.localizedDescription)")
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // print("❌ Location error: \(error.localizedDescription)")
    }
}
