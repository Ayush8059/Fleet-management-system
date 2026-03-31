import SwiftUI

struct VehicleListView: View {
    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var vehicleViewModel = VehicleViewModel()
    @State private var showAddEditVehicle = false
    @State private var selectedVehicle: Vehicle?
    @State private var showingDeleteAlert = false
    @State private var vehicleToDelete: Vehicle?
    @State private var searchText = ""
    private var initialFilter: VehicleFilter
    @State private var selectedFilter: VehicleFilter

    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)

    private var filteredVehicles: [Vehicle] {
        vehicleViewModel.vehicles.filter { vehicle in
            let matchesFilter: Bool
            switch selectedFilter {
            case .all:
                matchesFilter = true
            case .available:
                matchesFilter = vehicle.status == .available
            case .inUse:
                matchesFilter = vehicle.status == .onTrip
            case .maintenance:
                matchesFilter = vehicle.status == .inMaintenance
            }

            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if query.isEmpty { return matchesFilter }

            let lowercasedQuery = query.lowercased()
            return matchesFilter && (
                vehicle.vin.lowercased().contains(lowercasedQuery) ||
                vehicle.vehicleName.lowercased().contains(lowercasedQuery) ||
                vehicle.id.uuidString.lowercased().contains(lowercasedQuery)
            )
        }
    }

    init(initialFilter: VehicleFilter = .all) {
        self.initialFilter = initialFilter
        _selectedFilter = State(initialValue: initialFilter)
    }

    var body: some View {
        ZStack {
            AppColors.screenBackground(for: colorScheme).ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Vehicles")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundStyle(.primary)

                            Text("\(vehicleViewModel.vehicles.count) vehicles in fleet")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button {
                            selectedVehicle = nil
                            showAddEditVehicle = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.title2)
                                .foregroundColor(accent)
                                .padding(12)
                                .background(.ultraThinMaterial, in: Circle())
                                .overlay(
                                    Circle()
                                    .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
                                )
                                .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)

                        TextField("Search by ID or model", text: $searchText)
                            .textInputAutocapitalization(.none)
                            .disableAutocorrection(true)
                            .foregroundStyle(.primary)

                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppColors.cardBackground(for: colorScheme))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)

                    Picker("Filter", selection: $selectedFilter) {
                        ForEach(VehicleFilter.allCases, id: \.self) { filter in
                            Text(filter.title).tag(filter)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .frame(height: 36)

                    LazyVStack(spacing: 14) {
                        ForEach(filteredVehicles, id: \.id) { vehicle in
                            NavigationLink(destination: VehicleDetailsView(vehicle: vehicle, showEditVehicle: $showAddEditVehicle, selectedVehicle: $selectedVehicle)) {
                                VehicleRowCard(vehicle: vehicle, accent: accent)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    vehicleToDelete = vehicle
                                    showingDeleteAlert = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }

                        if filteredVehicles.isEmpty {
                            Text("No vehicles found")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.top, 30)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
            }
        }
        .sheet(isPresented: $showAddEditVehicle) {
            AddEditVehicleView(vehicle: selectedVehicle)
                .environmentObject(vehicleViewModel)
        }
        .alert("Are you sure you want to delete this vehicle?", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let vehicle = vehicleToDelete {
                    vehicleViewModel.deleteVehicle(vehicle)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
    }
}

enum VehicleFilter: CaseIterable {
    case all
    case available
    case inUse
    case maintenance

    var title: String {
        switch self {
        case .all: return "All"
        case .available: return "Available"
        case .inUse: return "In Use"
        case .maintenance: return "Maintenance"
        }
    }
}

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? accent : Color(.systemGray5))
                )
        }
        .buttonStyle(.plain)
    }
}

struct VehicleRowCard: View {
    @Environment(\.colorScheme) private var colorScheme
    var vehicle: Vehicle
    let accent: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "truck.box.fill")
                .font(.title2)
                .foregroundColor(accent)
                .frame(width: 40, height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGray6))
                )

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(vehicle.vehicleName)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Spacer()

                    StatusBadge(status: vehicle.status)
                }

                Text("VIN: \(vehicle.vin)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text("Type: \(vehicle.vehicleType.rawValue)  •  Year: \(String(vehicle.year))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(AppColors.cardBackground(for: colorScheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(accent.opacity(0.25), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 3)
    }

}

// Backward-compatible card used by MaintenanceRequest and other existing references.
struct VehicleCard: View {
    var vehicle: Vehicle
    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)

    var body: some View {
        VehicleRowCard(vehicle: vehicle, accent: accent)
    }
}

private struct StatusBadge: View {
    let status: VehicleStatus

    private var color: Color {
        switch status {
        case .available:
            return .green
        case .onTrip:
            return .blue
        case .inMaintenance:
            return .orange
        }
    }

    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.2))
            .foregroundColor(color)
            .clipShape(Capsule())
    }
}

struct VehicleListView_Previews: PreviewProvider {
    static var previews: some View {
        VehicleListView()
    }
}
    
