import SwiftUI
import MapKit
import FirebaseFirestore

struct AddEditTripView: View {
    
    @ObservedObject var tripViewModel: TripViewModel
    @ObservedObject var vehicleViewModel = VehicleViewModel()
    @ObservedObject var driverViewModel = DriverViewModel()
    @StateObject private var maintenanceVM = MaintenanceViewModel()
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var trip: Trip
    @State private var selectedDriverID: String = ""
    @State private var selectedVehicleID: String = ""
    @State private var selectedMaintenanceID: String = ""
    @State private var route: MKRoute?
    @StateObject private var speech = SpeechRecognizer()
    @State private var recordingField: String? = nil
    
    @StateObject private var startSearch = LocationSearchService()
    @StateObject private var endSearch = LocationSearchService()
    
    @State private var showStartSuggestions = false
    @State private var showEndSuggestions = false
    @State private var selectingStartSuggestion = false
    @State private var selectingEndSuggestion = false
    
    // DEV-125 Conflict Detection state
    @State private var isCheckingConflicts = false
    @State private var conflictMessages: [String] = []
    @State private var showConflictAlert = false
    @State private var isSaving = false
    
    // Local identifiable wrapper to avoid id: \.self on MKLocalSearchCompletion
    private struct CompletionItem: Identifiable, Equatable {
        let id: String
        let title: String
        let subtitle: String
        let completion: MKLocalSearchCompletion
        init(_ c: MKLocalSearchCompletion) {
            self.completion = c
            self.title = c.title
            self.subtitle = c.subtitle
            self.id = "\(self.title)|\(self.subtitle)"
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
        _selectedMaintenanceID = State(initialValue: trip?.assignedMaintenanceId ?? "")
    }
    
    var body: some View {
        // Precompute values to simplify the ViewBuilder
        let isEditing: Bool = tripViewModel.trips.contains { $0.id == trip.id }
        let filteredVehicles: [Vehicle] = vehicleViewModel.vehicles.filter { $0.status == .available && $0.vehicleType == trip.vehicleType }
        let availableDrivers: [Driver] = driverViewModel.drivers.filter {
            $0.driverStatus == .available &&
            $0.vehicleType.contains(where: { $0.rawValue == trip.vehicleType.rawValue })
        }
        let startItems: [CompletionItem] = startSearch.searchResults.map(CompletionItem.init)
        let endItems: [CompletionItem] = endSearch.searchResults.map(CompletionItem.init)
        
        NavigationView {
            Form {
                Section(header: Text("Location Details").bold()) {
                    
                    // START LOCATION
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            TextField("Enter start location", text: $trip.startLocation)
                                .onChange(of: trip.startLocation) { _, value in
                                    handleStartLocationChange(value)
                                }
                            
                            Button {
                                if recordingField == "start" {
                                    speech.stopRecording()
                                    trip.startLocation = speech.recognizedText
                                    recordingField = nil
                                } else {
                                    speech.startRecording()
                                    recordingField = "start"
                                }
                            } label: {
                                Image(systemName: recordingField == "start" ? "mic.fill" : "mic")
                                    .foregroundColor(AppColors.accent)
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
                                .onChange(of: trip.endLocation) { _, value in
                                    handleEndLocationChange(value)
                                }
                            
                            Button {
                                if recordingField == "end" {
                                    speech.stopRecording()
                                    trip.endLocation = speech.recognizedText
                                    recordingField = nil
                                } else {
                                    speech.startRecording()
                                    recordingField = "end"
                                }
                            } label: {
                                Image(systemName: recordingField == "end" ? "mic.fill" : "mic")
                                    .foregroundColor(AppColors.accent)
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
                    .onChange(of: trip.vehicleType) { _, newType in
                        selectedVehicleID = ""
                        
                        FirestoreService.shared.getAutoAssignedDriver(vehicleType: newType.rawValue) { driver in
                            if let driver = driver {
                                DispatchQueue.main.async {
                                    self.selectedDriverID = driver.id
                                }
                            }
                        }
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
                    .datePickerStyle(.compact)
                    .onChange(of: trip.startDate) { _, _ in
                        updateEndDate()
                    }
                    
                    DatePicker(
                        "End Date",
                        selection: $trip.endDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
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
                                    .tag(driver.id as String)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                    }
                }
                
                // MAINTENANCE ASSIGNMENT (Pre-Inspection)
                Section(header: Text("Assign Maintenance (Pre-Inspection)").bold()) {
                    let availableTechs = maintenanceVM.personnelList.filter { $0.status == "available" }
                    if availableTechs.isEmpty {
                        Text("No maintenance personnel available")
                            .foregroundColor(.gray)
                    } else {
                        Picker("Select Personnel", selection: $selectedMaintenanceID) {
                            Text("Auto-Assign").tag("")
                            ForEach(availableTechs) { tech in
                                Text(tech.name).tag(tech.id)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())

                        let autoAssigned = maintenanceVM.autoAssignPersonnel()
                        if selectedMaintenanceID.isEmpty {
                            Text(autoAssigned.map { "Auto-assign will pick: \($0.name)" } ?? "Auto-assign unavailable")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else if let selected = availableTechs.first(where: { $0.id == selectedMaintenanceID }) {
                            Text("Assigned to: \(selected.name)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Trip" : "New Trip")
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    if isCheckingConflicts {
                        ProgressView()
                    } else {
                        Button("Save") {
                            isSaving = true
                            isCheckingConflicts = true
                            FirestoreService.shared.checkTripConflicts(
                                vehicleID: selectedVehicleID,
                                driverID: selectedDriverID,
                                startDate: trip.startDate,
                                endDate: trip.endDate,
                                excludeTripID: isEditing ? trip.id.uuidString : nil
                            ) { conflicts in
                                isCheckingConflicts = false
                                if conflicts.isEmpty {
                                    saveTripToFirestore()
                                } else {
                                    isSaving = false
                                    conflictMessages = conflicts
                                    showConflictAlert = true
                                }
                            }
                        }
                        .disabled(!isFormValid || isSaving)
                    }
                }
            }
            .alert("Scheduling Conflict", isPresented: $showConflictAlert) {
                Button("Save Anyway", role: .destructive) {
                    saveTripToFirestore()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text(conflictMessages.joined(separator: "\n\n"))
            }
            .onAppear {
                driverViewModel.fetchDrivers()
                vehicleViewModel.fetchVehicles()
                maintenanceVM.fetchMaintenancePersonnel()
            }
        }
    }
    
    // MARK: - Location Handling
    private func handleStartLocationChange(_ value: String) {
        if selectingStartSuggestion {
            return
        }
        let query = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            startSearch.clearSearch()
            showStartSuggestions = false
            return
        }
        startSearch.updateSearch(query: query)
        showStartSuggestions = true
    }
    
    private func handleEndLocationChange(_ value: String) {
        if selectingEndSuggestion {
            return
        }
        let query = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            endSearch.clearSearch()
            showEndSuggestions = false
            return
        }
        endSearch.updateSearch(query: query)
        showEndSuggestions = true
    }
    
    private func handleStartSuggestionSelection(_ completion: MKLocalSearchCompletion) {
        selectingStartSuggestion = true
        showStartSuggestions = false
        startSearch.clearSearch()
        
        startSearch.resolveLocation(from: completion) { mapItem in
            DispatchQueue.main.async {
                if let mapItem = mapItem {
                    self.trip.startLocation = mapItem.placemark.title ?? completion.title
                } else {
                    self.trip.startLocation = completion.title
                }
                // Ensure list is fully dismissed and results cleared
                self.startSearch.clearSearch()
                self.showStartSuggestions = false
                self.fetchRoute()
                // Let TextField settle before enabling completer updates again.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    self.selectingStartSuggestion = false
                }
            }
        }
    }
    
    private func handleEndSuggestionSelection(_ completion: MKLocalSearchCompletion) {
        selectingEndSuggestion = true
        showEndSuggestions = false
        endSearch.clearSearch()
        
        endSearch.resolveLocation(from: completion) { mapItem in
            DispatchQueue.main.async {
                if let mapItem = mapItem {
                    self.trip.endLocation = mapItem.placemark.title ?? completion.title
                } else {
                    self.trip.endLocation = completion.title
                }
                // Ensure list is fully dismissed and results cleared
                self.endSearch.clearSearch()
                self.showEndSuggestions = false
                self.fetchRoute()
                // Let TextField settle before enabling completer updates again.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    self.selectingEndSuggestion = false
                }
            }
        }
    }
    
    private func clearStartLocation() {
        withAnimation {
            trip.startLocation = ""
            showStartSuggestions = false
            startSearch.clearSearch()
            selectingStartSuggestion = false
        }
    }
    
    private func clearEndLocation() {
        withAnimation {
            trip.endLocation = ""
            showEndSuggestions = false
            endSearch.clearSearch()
            selectingEndSuggestion = false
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
        let isEditing: Bool = tripViewModel.trips.contains { $0.id == trip.id }
        
        trip.driver = selectedDriverID
        trip.vehicleID = selectedVehicleID
        
        // Auto-assign if not selected
        var effectiveMaintenanceID = selectedMaintenanceID
        if effectiveMaintenanceID.isEmpty {
            effectiveMaintenanceID = maintenanceVM.autoAssignPersonnel()?.id ?? ""
        }
        
        let driver = driverViewModel.drivers
            .first(where: { $0.id == selectedDriverID })
        let vehicle = vehicleViewModel.vehicles.first(where: { $0.id.uuidString == selectedVehicleID })
        
        _ = driver?.name
        _ = vehicle?.vehicleName
        
        let driverEmail = driver?.email ?? ""
        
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
            "driverEmail": driverEmail,
            "status": isEditing ? trip.status : "pending_driver_ack",
            "inspectionStatus": isEditing ? (trip.inspectionStatus ?? "not_started") : "not_started",
            "assignedMaintenanceId": effectiveMaintenanceID
        ]
        
        let db = Firestore.firestore()
        
        // Save/Update Trip
        db.collection("trips").document(trip.id.uuidString).setData(tripData) { error in
            if let error = error {
                print("Error saving trip: \(error.localizedDescription)")
            } else {
                print("Trip saved successfully")
                
                if !isEditing {
                    // Notification to Driver only for new trips
                    NotificationViewModel.sendNotification(
                        type: .newTripAssigned,
                        title: "New Trip Assigned",
                        message: "A new trip from \(trip.startLocation) to \(trip.endLocation) has been assigned to you. Please accept to proceed with vehicle inspection.",
                        recipientRole: "driver",
                        recipientID: selectedDriverID,
                        relatedID: trip.id.uuidString
                    )
                    
                    // Email to Driver
                    FirestoreService.shared.sendTripAssignEmail(
                        to: driverEmail,
                        start: trip.startLocation,
                        end: trip.endLocation
                    )
                }
                
                dismiss()
            }
        }
    }
}
