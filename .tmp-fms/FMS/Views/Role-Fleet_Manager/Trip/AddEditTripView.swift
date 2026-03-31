import SwiftUI
import MapKit
import FirebaseFirestore

struct AddEditTripView: View {
    
    @ObservedObject var tripViewModel: TripViewModel
    @ObservedObject var vehicleViewModel = VehicleViewModel()
    @ObservedObject var driverViewModel = DriverViewModel()
    
    @Environment(\.presentationMode) var presentationMode
    
    @State private var trip: Trip
    @State private var selectedDriverID: String = ""
    @State private var selectedVehicleID: String = ""
    @State private var route: MKRoute?
    
    @StateObject private var startSearch = LocationSearchService()
    @StateObject private var endSearch = LocationSearchService()
    
    @State private var showStartSuggestions = false
    @State private var showEndSuggestions = false
    @State private var selectingSuggestion = false
    
    // Local identifiable wrapper to avoid id: \.self on MKLocalSearchCompletion
    private struct CompletionItem: Identifiable, Equatable {
        let id = UUID()
        let title: String
        let subtitle: String
        let completion: MKLocalSearchCompletion
        init(_ c: MKLocalSearchCompletion) {
            self.completion = c
            self.title = c.title
            self.subtitle = c.subtitle ?? ""
        }
    }
    
    var isFormValid: Bool {
        !trip.startLocation.isEmpty &&
        !trip.endLocation.isEmpty &&
        !selectedVehicleID.isEmpty &&
        !trip.eta.isEmpty &&
        !trip.distance.isEmpty &&
        !selectedDriverID.isEmpty
    }
    
    init(tripViewModel: TripViewModel, trip: Trip?) {
        self.tripViewModel = tripViewModel
        
        _trip = State(initialValue: trip ?? Trip(
            startLocation: "",
            endLocation: "",
            vehicleType: .car,
            vehicleID: "",
            eta: "",
            distance: "",
            startDate: Date(),
            endDate: Date(),
            driver: ""
        ))
        
        _selectedDriverID = State(initialValue: trip?.driver ?? "")
        _selectedVehicleID = State(initialValue: trip?.vehicleID ?? "")
    }
    
    var body: some View {
        // Precompute values to simplify the ViewBuilder
        let isEditing: Bool = tripViewModel.trips.contains { $0.id == trip.id }
        let filteredVehicles: [Vehicle] = vehicleViewModel.vehicles.filter { $0.status == .available && $0.vehicleType == trip.vehicleType }
        let availableDrivers: [Driver] = driverViewModel.drivers.filter { $0.driverStatus == .available }
        let startItems: [CompletionItem] = startSearch.searchResults.map(CompletionItem.init)
        let endItems: [CompletionItem] = endSearch.searchResults.map(CompletionItem.init)
        
        NavigationView {
            Form {
                Section(header: Text("Location Details").bold()) {
                    
                    // START LOCATION
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            TextField("Enter start location", text: $trip.startLocation)
                                .onChange(of: trip.startLocation) { value in
                                    handleStartLocationChange(value)
                                }
                            
                            if !trip.startLocation.isEmpty {
                                Button {
                                    clearStartLocation()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                        .contentShape(Rectangle())
                                }
                            }
                        }
                        
                        if showStartSuggestions && !startItems.isEmpty {
                            ScrollView {
                                LazyVStack(spacing: 0) {
                                    ForEach(startItems) { item in
                                        Button {
                                            handleStartSuggestionSelection(item.completion)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(item.title)
                                                    .font(.body)
                                                    .foregroundColor(.primary)
                                                    .lineLimit(1)
                                                Text(item.subtitle)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                    .lineLimit(1)
                                                    .opacity(item.subtitle.isEmpty ? 0 : 1)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(.vertical, 12)
                                            .padding(.horizontal, 12)
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                            .frame(maxHeight: 200)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .padding(.horizontal, 4)
                        }
                    }
                    
                    // END LOCATION
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            TextField("Enter end location", text: $trip.endLocation)
                                .onChange(of: trip.endLocation) { value in
                                    handleEndLocationChange(value)
                                }
                            
                            if !trip.endLocation.isEmpty {
                                Button {
                                    clearEndLocation()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                        .contentShape(Rectangle())
                                }
                            }
                        }
                        
                        if showEndSuggestions && !endItems.isEmpty {
                            ScrollView {
                                LazyVStack(spacing: 0) {
                                    ForEach(endItems) { item in
                                        Button {
                                            handleEndSuggestionSelection(item.completion)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(item.title)
                                                    .font(.body)
                                                    .foregroundColor(.primary)
                                                    .lineLimit(1)
                                                Text(item.subtitle)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                    .lineLimit(1)
                                                    .opacity(item.subtitle.isEmpty ? 0 : 1)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(.vertical, 12)
                                            .padding(.horizontal, 12)
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                            .frame(maxHeight: 200)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .padding(.horizontal, 4)
                        }
                    }
                }
                
                // VEHICLE SECTION
                Section(header: Text("Vehicle Information").bold()) {
                    Picker("Vehicle Type", selection: $trip.vehicleType) {
                        ForEach(VehicleType.allCases, id: \.self) { type in
                            Text(type.rawValue.capitalized).tag(type)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .onChange(of: trip.vehicleType) { _ in
                        selectedVehicleID = ""
                    }
                    
                    if filteredVehicles.isEmpty {
                        Text("No available vehicles of this type")
                            .foregroundColor(.gray)
                    } else {
                        Picker("Select Vehicle", selection: $selectedVehicleID) {
                            ForEach(filteredVehicles) { vehicle in
                                Text(vehicle.vehicleName)
                                    .tag(vehicle.id.uuidString as String)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                    }
                }
                
                // TRIP DETAILS
                Section(header: Text("Trip Details").bold()) {
                    TextField("ETA (min)", text: $trip.eta)
                        .disabled(true)
                    
                    TextField("Distance (km)", text: $trip.distance)
                        .disabled(true)
                }
                
                // SCHEDULE
                Section(header: Text("Schedule").bold()) {
                    DatePicker(
                        "Start Date",
                        selection: $trip.startDate,
                        in: Date()...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .onChange(of: trip.startDate) { _ in
                        updateEndDate()
                    }
                    
                    DatePicker(
                        "End Date",
                        selection: $trip.endDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .disabled(true)
                }
                
                // DRIVER
                Section(header: Text("Assign Driver").bold()) {
                    if availableDrivers.isEmpty {
                        Text("No available drivers")
                            .foregroundColor(.gray)
                    } else {
                        Picker("Select Driver", selection: $selectedDriverID) {
                            ForEach(availableDrivers) { driver in
                                Text(driver.name)
                                    .tag(driver.id.uuidString as String)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Trip" : "New Trip")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveTripToFirestore()
                    }
                    .disabled(!isFormValid)
                }
            }
            .onAppear {
                driverViewModel.fetchDrivers()
                vehicleViewModel.fetchVehicles()
            }
        }
    }
    
    // MARK: - Location Handling
    private func handleStartLocationChange(_ value: String) {
        if selectingSuggestion {
            selectingSuggestion = false
            return
        }
        startSearch.updateSearch(query: value)
        showStartSuggestions = !value.isEmpty
    }

    private func handleEndLocationChange(_ value: String) {
        if selectingSuggestion {
            selectingSuggestion = false
            return
        }
        endSearch.updateSearch(query: value)
        showEndSuggestions = !value.isEmpty
    }
    
    private func handleStartSuggestionSelection(_ completion: MKLocalSearchCompletion) {
        selectingSuggestion = true
        showStartSuggestions = false
        
        startSearch.resolveLocation(from: completion) { mapItem in
            DispatchQueue.main.async {
                if let mapItem = mapItem {
                    self.trip.startLocation = mapItem.placemark.title ?? completion.title
                } else {
                    self.trip.startLocation = completion.title
                }
                // Ensure list is fully dismissed and results cleared
                self.startSearch.searchResults = []
                self.showStartSuggestions = false
                self.selectingSuggestion = false
                self.fetchRoute()
            }
        }
    }

    private func handleEndSuggestionSelection(_ completion: MKLocalSearchCompletion) {
        selectingSuggestion = true
        showEndSuggestions = false
        
        endSearch.resolveLocation(from: completion) { mapItem in
            DispatchQueue.main.async {
                if let mapItem = mapItem {
                    self.trip.endLocation = mapItem.placemark.title ?? completion.title
                } else {
                    self.trip.endLocation = completion.title
                }
                // Ensure list is fully dismissed and results cleared
                self.endSearch.searchResults = []
                self.showEndSuggestions = false
                self.selectingSuggestion = false
                self.fetchRoute()
            }
        }
    }
    
    private func clearStartLocation() {
        withAnimation {
            trip.startLocation = ""
            showStartSuggestions = false
            startSearch.searchResults = []
            selectingSuggestion = false
        }
    }
    
    private func clearEndLocation() {
        withAnimation {
            trip.endLocation = ""
            showEndSuggestions = false
            endSearch.searchResults = []
            selectingSuggestion = false
        }
    }
    
    // MARK: - Route Calculation
    func updateEndDate() {
        guard let etaMinutes = Int(trip.eta.replacingOccurrences(of: " min", with: "")) else { return }
        
        trip.endDate = Calendar.current.date(
            byAdding: .minute,
            value: etaMinutes,
            to: trip.startDate
        ) ?? trip.startDate
    }
    
    func fetchRoute() {
        guard !trip.startLocation.isEmpty,
              !trip.endLocation.isEmpty else { return }
        
        let startRequest = MKLocalSearch.Request()
        startRequest.naturalLanguageQuery = trip.startLocation
        
        MKLocalSearch(request: startRequest).start { startResponse, _ in
            guard let startCoordinate = startResponse?.mapItems.first?.placemark.coordinate else { return }
            
            let endRequest = MKLocalSearch.Request()
            endRequest.naturalLanguageQuery = trip.endLocation
            
            MKLocalSearch(request: endRequest).start { endResponse, _ in
                guard let endCoordinate = endResponse?.mapItems.first?.placemark.coordinate else { return }
                
                let startPlacemark = MKPlacemark(coordinate: startCoordinate)
                let endPlacemark = MKPlacemark(coordinate: endCoordinate)
                
                let directionRequest = MKDirections.Request()
                directionRequest.source = MKMapItem(placemark: startPlacemark)
                directionRequest.destination = MKMapItem(placemark: endPlacemark)
                directionRequest.transportType = .automobile
                
                MKDirections(request: directionRequest).calculate { response, _ in
                    DispatchQueue.main.async {
                        guard let route = response?.routes.first else { return }
                        
                        self.route = route
                        self.trip.distance = "\(String(format: "%.2f", route.distance / 1000)) km"
                        self.trip.eta = "\(String(format: "%.0f", route.expectedTravelTime / 60)) min"
                        self.updateEndDate()
                    }
                }
            }
        }
    }
    
    // MARK: - Firestore Save
    func saveTripToFirestore() {
        trip.driver = selectedDriverID
        trip.vehicleID = selectedVehicleID
        
        let driverName = driverViewModel.drivers
            .first(where: { $0.id.uuidString == selectedDriverID })?.name
            ?? "Unknown Driver"
        
        let tripData: [String: Any] = [
            "id": trip.id.uuidString,
            "startLocation": trip.startLocation,
            "endLocation": trip.endLocation,
            "vehicleType": trip.vehicleType.rawValue,
            "vehicleID": trip.vehicleID,
            "eta": trip.eta,
            "distance": trip.distance,
            "startDate": trip.startDate,
            "endDate": trip.endDate,
            "driver": trip.driver,
            "driverName": driverName,
            "status": trip.status
        ]
        
        Firestore.firestore()
            .collection("trips")
            .document(trip.id.uuidString)
            .setData(tripData) { error in
                if let error = error {
                    print("Error saving trip: \(error.localizedDescription)")
                } else {
                    print("Trip saved successfully")
                    self.presentationMode.wrappedValue.dismiss()
                }
            }
    }
}
