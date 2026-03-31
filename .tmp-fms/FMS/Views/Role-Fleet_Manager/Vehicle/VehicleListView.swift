import SwiftUI

struct VehicleListView: View {
    @StateObject private var vehicleViewModel = VehicleViewModel()
    @State private var showAddEditVehicle = false
    @State private var selectedVehicle: Vehicle?
    @State private var showingDeleteAlert = false
    @State private var vehicleToDelete: Vehicle?
    @State private var searchText = ""
    @State private var selectedFilter: VehicleFilter = .all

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

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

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
                                .background(Color(.systemBackground), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)

                    TextField("Search by ID or model", text: $searchText)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(.systemGray6))
                        )
                    .foregroundStyle(.primary)
                        .padding(.horizontal, 20)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(VehicleFilter.allCases, id: \.self) { filter in
                                FilterChip(
                                    title: filter.title,
                                    isSelected: selectedFilter == filter,
                                    accent: accent
                                ) {
                                    selectedFilter = filter
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }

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
    }
}

private enum VehicleFilter: CaseIterable {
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
                    Text(vehicle.vin)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Spacer()

                    StatusBadge(status: vehicle.status)
                }

                Text(vehicle.vehicleName)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text("Type: \(vehicle.vehicleType.rawValue)  •  Year: \(vehicle.year)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(.ultraThinMaterial)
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
