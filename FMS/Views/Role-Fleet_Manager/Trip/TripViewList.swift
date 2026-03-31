import SwiftUI

struct TripListView: View {

    @Environment(\.colorScheme) private var colorScheme
    @StateObject var viewModel = TripViewModel()
    @State private var showingAddTrip = false
    @State private var tripToDelete: Trip?
    @State private var showingDeleteConfirm = false
    @State private var selectedStatus = "All"
    let tripStatuses = ["All", "Accepted", "Started", "Completed"]
    
    var filteredAndSortedTrips: [Trip] {
        var filtered = viewModel.trips
        if selectedStatus != "All" {
            filtered = filtered.filter { $0.status.lowercased() == selectedStatus.lowercased() }
        }
        // Most recent trips appear first
        return filtered.sorted { $0.startDate > $1.startDate }
    }
    
    var body: some View {
        
        ZStack {
            AppColors.screenBackground(for: colorScheme)
                .ignoresSafeArea()
            
            ScrollView {
                
                VStack(alignment: .leading, spacing: 18) {
                    ScreenHeaderView(title: "Trips") {
                        Button {
                                showingAddTrip = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.title2)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: Circle())
                                    .overlay(
                                        Circle().stroke(Color.white.opacity(0.06), lineWidth: 1)
                                    )
                                    .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
                            }
                    }
                    
                    Picker("Status Filter", selection: $selectedStatus) {
                        ForEach(tripStatuses, id: \.self) { status in
                            Text(status).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.bottom, 8)

                    ForEach(filteredAndSortedTrips) { trip in
                        
                        NavigationLink(destination: TripDetailsView(trip: trip)) {
                            
                            TripCardView(trip: trip)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if trip.status.lowercased() == "completed" {
                                Button(role: .destructive) {
                                    tripToDelete = trip
                                    showingDeleteConfirm = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        .swipeActions(allowsFullSwipe: false) {
                            if trip.status.lowercased() == "completed" {
                                Button(role: .destructive) {
                                    tripToDelete = trip
                                    showingDeleteConfirm = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 120)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAddTrip) {
            AddEditTripView(tripViewModel: viewModel, trip: nil)
        }
        .confirmationDialog("Delete Completed Trip?",
                            isPresented: $showingDeleteConfirm,
                            titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let trip = tripToDelete {
                    viewModel.deleteTrip(trip)
                }
            }
            Button("Cancel", role: .cancel) {
                tripToDelete = nil
            }
        } message: {
            Text("This action cannot be undone.")
        }
        .onAppear {
            viewModel.fetchTrips()
        }
    }
}


