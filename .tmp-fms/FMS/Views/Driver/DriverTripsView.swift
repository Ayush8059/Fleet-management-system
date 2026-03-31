import SwiftUI

// MARK: - Dark Theme Colors
private let dkBg = Color(red: 0.07, green: 0.07, blue: 0.09)
private let dkCard = Color(red: 0.13, green: 0.13, blue: 0.16)
private let dkBorder = Color.white.opacity(0.06)
private let dkText = Color.white
private let dkSecondary = Color.white.opacity(0.5)
private let dkAccent = Color.cyan

struct DriverTripsView: View {
    @ObservedObject var tripViewModel: TripViewModel
    @State private var selectedSegment = "Ongoing"
    @State private var showNavigationForTrip = false
    let segments = ["Ongoing", "Upcoming", "Completed"]

    var filteredTrips: [Trip] {
        switch selectedSegment {
        case "Upcoming":
            return tripViewModel.trips.filter { $0.status == "Accepted" || $0.status == "Pending" }
        case "Completed":
            return tripViewModel.trips.filter { $0.status == "Completed" }
        default:
            return tripViewModel.trips.filter { $0.status == "Started" }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerBar
                segmentPicker
                tripsList
            }
            .background(dkBg.ignoresSafeArea())
            .navigationBarHidden(true)
            .onAppear { tripViewModel.fetchTrips() }
            .fullScreenCover(isPresented: $showNavigationForTrip) {
                DriverNavigationView(tripViewModel: tripViewModel)
            }
        }
    }

    private var headerBar: some View {
        HStack {
            Text("My Trips")
                .font(.title.bold())
                .foregroundColor(dkText)
            Spacer()
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private var segmentPicker: some View {
        Picker("Trip Type", selection: $selectedSegment) {
            ForEach(segments, id: \.self) { Text($0) }
        }
        .pickerStyle(SegmentedPickerStyle())
        .padding(.horizontal)
        .padding(.bottom, 10)
    }

    private var tripsList: some View {
        ScrollView {
            VStack(spacing: 12) {
                if filteredTrips.isEmpty {
                    emptyState
                } else {
                    ForEach(filteredTrips) { trip in
                        DriverTripCard(
                            trip: trip,
                            tripViewModel: tripViewModel,
                            onStartTrip: { showNavigationForTrip = true }
                        )
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 120)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: emptyIcon)
                .font(.system(size: 50))
                .foregroundColor(dkSecondary)
            Text("No \(selectedSegment.lowercased()) trips")
                .font(.headline)
                .foregroundColor(dkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    private var emptyIcon: String {
        switch selectedSegment {
        case "Ongoing": return "car.side"
        case "Upcoming": return "calendar"
        default: return "checkmark.circle"
        }
    }
}


// MARK: - Driver Trip Card (Dark)
struct DriverTripCard: View {
    var trip: Trip
    @ObservedObject var tripViewModel: TripViewModel
    @State private var tripStatus: String
    @State private var showStartTripAlert = false
    @State private var showEndTripAlert = false
    var onStartTrip: (() -> Void)? = nil

    init(trip: Trip, tripViewModel: TripViewModel, onStartTrip: (() -> Void)? = nil) {
        self.trip = trip
        self.tripViewModel = tripViewModel
        self.onStartTrip = onStartTrip
        _tripStatus = State(initialValue: trip.status)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            topRow
            routeInfo
            actionRow
        }
        .padding(16)
        .background(dkCard)
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(dkBorder, lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
    }

    // MARK: - Sub-views
    private var topRow: some View {
        HStack {
            HStack(spacing: 6) {
                Circle().fill(statusColor).frame(width: 8, height: 8)
                Text(tripStatus)
                    .font(.caption).bold()
                    .foregroundColor(statusColor)
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 10)
            .background(statusColor.opacity(0.15))
            .clipShape(Capsule())

            Spacer()

            Text(trip.vehicleType.rawValue)
                .font(.caption).bold()
                .foregroundColor(dkAccent)
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
                .background(dkAccent.opacity(0.15))
                .cornerRadius(8)
        }
    }

    private var routeInfo: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 4) {
                Circle().fill(dkAccent).frame(width: 10, height: 10)
                Rectangle().fill(dkSecondary).frame(width: 2, height: 24)
                Circle().fill(Color.red).frame(width: 10, height: 10)
            }
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("From").font(.caption2).foregroundColor(dkSecondary)
                    Text(trip.startLocation).font(.subheadline.bold()).foregroundColor(dkText).lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("To").font(.caption2).foregroundColor(dkSecondary)
                    Text(trip.endLocation).font(.subheadline.bold()).foregroundColor(dkText).lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(trip.eta).font(.caption).foregroundColor(dkSecondary)
                if !trip.distance.isEmpty {
                    Text("\(trip.distance)").font(.caption).foregroundColor(dkSecondary)
                }
            }
        }
    }

    @ViewBuilder
    private var actionRow: some View {
        HStack(spacing: 12) {
            if tripStatus == "Pending" {
                Button("Accept") { updateTripStatus(newStatus: "Accepted") }
                    .buttonStyle(DarkTripButtonStyle(color: dkAccent))
                Button("Reject") { updateTripStatus(newStatus: "Declined") }
                    .buttonStyle(DarkTripButtonStyle(color: .red.opacity(0.8)))
            } else if tripStatus == "Accepted" {
                Button(action: { showStartTripAlert = true }) {
                    HStack { Image(systemName: "play.fill"); Text("Start Trip") }
                }
                .buttonStyle(DarkTripButtonStyle(color: dkAccent))
                .alert("Start Trip", isPresented: $showStartTripAlert) {
                    Button("Cancel", role: .cancel) {}
                    Button("Start") { updateTripStatus(newStatus: "Started"); onStartTrip?() }
                } message: { Text("Begin this trip? Navigation will open automatically.") }
            } else if tripStatus == "Started" {
                HStack(spacing: 8) {
                    Image(systemName: "antenna.radiowaves.left.and.right").foregroundColor(.green)
                    Text("Trip in Progress").font(.subheadline.bold()).foregroundColor(.green)
                }
                .padding(.vertical, 8).padding(.horizontal, 16)
                .background(Color.green.opacity(0.15)).clipShape(Capsule())
            } else if tripStatus == "Completed" {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Trip Completed")
                }
                .font(.subheadline.bold()).foregroundColor(.green)
            } else if tripStatus == "Declined" {
                Text("Trip Declined").font(.subheadline.bold()).foregroundColor(.red)
            }
        }
        .padding(.top, 4)
    }

    private var statusColor: Color {
        switch tripStatus {
        case "Started": return .green
        case "Accepted": return .cyan
        case "Pending": return .orange
        case "Completed": return .green
        case "Declined": return .red
        default: return .gray
        }
    }

    private func updateTripStatus(newStatus: String) {
        tripStatus = newStatus
        tripViewModel.updateTripStatus(tripID: trip.id.uuidString, newStatus: newStatus)
    }
}

// MARK: - Dark Button Style
struct DarkTripButtonStyle: ButtonStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline).bold()
            .padding(.vertical, 8)
            .padding(.horizontal, 20)
            .background(color)
            .foregroundColor(.white)
            .cornerRadius(12)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    DriverTripsView(tripViewModel: TripViewModel())
        .preferredColorScheme(.dark)
}
