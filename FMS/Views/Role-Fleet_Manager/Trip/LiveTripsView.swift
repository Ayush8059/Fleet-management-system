import SwiftUI
import MapKit
import CoreLocation

struct LiveTripsView: View {
    @State private var activeTrips: [Trip] = []
    @State private var geocodedCoords: [String: CLLocationCoordinate2D] = [:]
    @State private var routePolylines: [String: MKPolyline] = [:]
    @StateObject private var driverViewModel = DriverViewModel()
    @State private var mapPosition: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 20.59, longitude: 78.96),
        span: MKCoordinateSpan(latitudeDelta: 5.0, longitudeDelta: 5.0)
    ))
    
    private var mappableTrips: [Trip] {
        activeTrips.filter { coordinateFor($0) != nil }
    }
    
    var body: some View {
        Map(position: $mapPosition) {
            ForEach(Array(routePolylines.keys), id: \.self) { tripID in
                if let polyline = routePolylines[tripID] {
                    MapPolyline(polyline)
                        .stroke(routeColor(for: tripID), lineWidth: 4)
                }
            }

            ForEach(mappableTrips) { trip in
                if let coord = coordinateFor(trip) {
                    Annotation("", coordinate: coord) {
                        TripMapAnnotation(trip: trip, driverName: driverName(for: trip))
                    }
                }
            }
        }
        .overlay(alignment: .top) {
            if mappableTrips.isEmpty && !activeTrips.isEmpty {
                Text("Locating vehicles...")
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 12)
            }
        }
        .overlay {
            if activeTrips.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "map")
                        .font(.system(size: 40))
                        .foregroundStyle(AppColors.accent.opacity(0.9))
                    Text("No active trips")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text("Active trips will appear on the map in real time.")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(40)
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .navigationTitle("Live Fleet Tracking")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onAppear {
            FirestoreService.shared.listenToActiveTrips { trips in
                self.activeTrips = trips
                geocodeTrips(trips)
                buildRouteOverlays(for: trips)
            }
        }
    }
    
    private func coordinateFor(_ trip: Trip) -> CLLocationCoordinate2D? {
        if let lat = trip.currentLat, let lng = trip.currentLng {
            let liveCoord = CLLocationCoordinate2D(latitude: lat, longitude: lng)
            if isIndiaCoordinate(liveCoord) {
                return liveCoord
            }
        }
        if let geocoded = geocodedCoords[trip.id.uuidString], isIndiaCoordinate(geocoded) {
            return geocoded
        }
        return nil
    }
    
    private func geocodeTrips(_ trips: [Trip]) {
        var pendingCount = 0
        var completedCount = 0
        
        for trip in trips {
            let key = trip.id.uuidString
            if trip.currentLat != nil && trip.currentLng != nil {
                geocodedCoords[key] = CLLocationCoordinate2D(
                    latitude: trip.currentLat!, longitude: trip.currentLng!
                )
                continue
            }
            if geocodedCoords[key] != nil { continue }
            
            pendingCount += 1
            CLGeocoder().geocodeAddressString(trip.startLocation) { placemarks, _ in
                DispatchQueue.main.async {
                    if let coord = placemarks?.first?.location?.coordinate {
                        geocodedCoords[key] = coord
                    }
                    completedCount += 1
                    if completedCount >= pendingCount {
                        updateMapRegion()
                        buildRouteOverlays(for: trips)
                    }
                }
            }
        }
        
        if pendingCount == 0 {
            updateMapRegion()
            buildRouteOverlays(for: trips)
        }
    }

    private func buildRouteOverlays(for trips: [Trip]) {
        let tripIDs = Set(trips.map { $0.id.uuidString })
        routePolylines = routePolylines.filter { tripIDs.contains($0.key) }

        for trip in trips.prefix(8) {
            let tripID = trip.id.uuidString
            guard routePolylines[tripID] == nil else { continue }
            resolveRoute(for: trip) { polyline in
                DispatchQueue.main.async {
                    if let polyline = polyline {
                        routePolylines[tripID] = polyline
                    }
                }
            }
        }
    }

    private func resolveRoute(for trip: Trip, completion: @escaping (MKPolyline?) -> Void) {
        if let storedPath = trip.selectedRoutePath, storedPath.count > 1 {
            let coords = storedPath.compactMap { pair -> CLLocationCoordinate2D? in
                guard pair.count == 2 else { return nil }
                return CLLocationCoordinate2D(latitude: pair[0], longitude: pair[1])
            }
            if coords.count > 1 {
                completion(MKPolyline(coordinates: coords, count: coords.count))
                return
            }
        }

        let destinationQuery = trip.endLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !destinationQuery.isEmpty else {
            completion(nil)
            return
        }

        let destinationRequest = MKLocalSearch.Request()
        destinationRequest.naturalLanguageQuery = destinationQuery
        MKLocalSearch(request: destinationRequest).start { destinationResponse, _ in
            guard let destination = destinationResponse?.mapItems.first else {
                completion(nil)
                return
            }

            let sourceCoordinate: CLLocationCoordinate2D?
            if let lat = trip.currentLat, let lng = trip.currentLng {
                sourceCoordinate = CLLocationCoordinate2D(latitude: lat, longitude: lng)
            } else {
                sourceCoordinate = geocodedCoords[trip.id.uuidString]
            }

            guard let sourceCoordinate else {
                completion(nil)
                return
            }

            let request = MKDirections.Request()
            request.source = MKMapItem(placemark: MKPlacemark(coordinate: sourceCoordinate))
            request.destination = destination
            request.transportType = .automobile

            MKDirections(request: request).calculate { response, _ in
                completion(response?.routes.first?.polyline)
            }
        }
    }
    
    private func updateMapRegion() {
        let coords = mappableTrips.compactMap { coordinateFor($0) }
        guard !coords.isEmpty else {
            mapPosition = .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 20.59, longitude: 78.96),
                span: MKCoordinateSpan(latitudeDelta: 5.0, longitudeDelta: 5.0)
            ))
            return
        }
        
        if coords.count == 1 {
            mapPosition = .region(MKCoordinateRegion(
                center: coords[0],
                span: MKCoordinateSpan(latitudeDelta: 0.15, longitudeDelta: 0.15)
            ))
        } else {
            let minLat = coords.map { $0.latitude }.min()!
            let maxLat = coords.map { $0.latitude }.max()!
            let minLng = coords.map { $0.longitude }.min()!
            let maxLng = coords.map { $0.longitude }.max()!
            
            let center = CLLocationCoordinate2D(
                latitude: (minLat + maxLat) / 2,
                longitude: (minLng + maxLng) / 2
            )
            let span = MKCoordinateSpan(
                latitudeDelta: max((maxLat - minLat) * 1.5, 0.1),
                longitudeDelta: max((maxLng - minLng) * 1.5, 0.1)
            )
            mapPosition = .region(MKCoordinateRegion(center: center, span: span))
        }
    }

    private func driverName(for trip: Trip) -> String {
        if let matched = driverViewModel.drivers.first(where: { $0.id == trip.driver }) {
            return matched.name
        }
        return trip.driver
    }

    private func isIndiaCoordinate(_ coordinate: CLLocationCoordinate2D) -> Bool {
        (6.0...38.5).contains(coordinate.latitude) &&
        (68.0...98.5).contains(coordinate.longitude)
    }

    private func routeColor(for tripID: String) -> Color {
        let palette: [Color] = [
            .blue, .green, .orange, .purple, .pink, .teal, .indigo, .mint, .cyan, .yellow
        ]
        let index = abs(tripID.hashValue) % palette.count
        return palette[index].opacity(0.92)
    }
}

struct TripMapAnnotation: View {
    let trip: Trip
    let driverName: String
    @State private var showDetails = false
    
    var body: some View {
        VStack(spacing: 0) {
            if showDetails {
                VStack(alignment: .leading, spacing: 4) {
                    Text(driverName)
                        .font(.caption.weight(.bold))
                        .lineLimit(2)
                    Text("From: \(trip.startLocation)")
                        .font(.caption2)
                        .foregroundColor(AppColors.accent)
                        .lineLimit(2)
                    Text("To: \(trip.endLocation)")
                        .font(.caption2)
                        .foregroundColor(AppColors.accent)
                        .lineLimit(2)
                }
                .padding(8)
                .frame(width: 220, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .background(Color(.systemBackground))
                .cornerRadius(8)
                .shadow(radius: 4)
                .offset(x: 70, y: -4)
            }
            
            ZStack {
                Circle()
                    .fill(AppColors.accent)
                    .frame(width: 36, height: 36)
                Circle()
                    .fill(AppColors.accent.opacity(0.3))
                    .frame(width: 46, height: 46)
                Image(systemName: "car.fill")
                    .foregroundColor(.white)
                    .font(.system(size: 16))
            }
            .shadow(color: AppColors.accent.opacity(0.4), radius: 6, x: 0, y: 3)
            .onTapGesture {
                withAnimation(.spring()) {
                    showDetails.toggle()
                }
            }
        }
    }
}

#Preview {
    NavigationView {
        LiveTripsView()
    }
}
