import SwiftUI
import UIKit

// MARK: - Theme

private let dkBg = Color(red: 0.11, green: 0.11, blue: 0.12)
private let dkCard = Color(red: 0.16, green: 0.16, blue: 0.18)
private let dkBorder = Color.white.opacity(0.1)
private let dkText = Color.white
private let dkSecondary = Color.white.opacity(0.6)
private let dkAccent = Color(red: 0.10, green: 0.65, blue: 0.85)

private let ltBg = Color(uiColor: .systemGroupedBackground)
private let ltCard = Color.white
private let ltBorder = Color.black.opacity(0.08)
private let ltText = Color.black
private let ltSecondary = Color.black.opacity(0.6)

// MARK: - Main View
struct DriverTripsView: View {
    @ObservedObject var tripViewModel: TripViewModel
    @State private var selectedSegment = "Ongoing"
    @State private var showNavigationForTrip = false
    let segments = ["Ongoing", "Upcoming", "Completed"]
    
    @Environment(\.colorScheme) var scheme
    
    private var bg: Color { scheme == .dark ? dkBg : ltBg }
    private var text: Color { scheme == .dark ? dkText : ltText }
    private var secondary: Color { scheme == .dark ? dkSecondary : ltSecondary }
    private var accent: Color { dkAccent }

    var filteredTrips: [Trip] {
        switch selectedSegment {
        case "Upcoming":
            return tripViewModel.trips.filter { ["pending_driver_ack", "Accepted", "ready_for_start", "awaiting_preinspection", "pending_manager_approval", "Pending"].contains($0.status) }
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
            .background(bg.ignoresSafeArea())
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showNavigationForTrip) {
                DriverNavigationView(tripViewModel: tripViewModel)
            }
        }
    }

    private var headerBar: some View {
        HStack {
            Text("My Trips")
                .font(.title.bold())
                .foregroundColor(text)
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
        .pickerStyle(.segmented)
        .tint(accent)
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
                .foregroundColor(secondary)

            Text("No \(selectedSegment.lowercased()) trips")
                .font(.headline)
                .foregroundColor(secondary)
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

// MARK: - Trip Card
struct DriverTripCard: View {
    var trip: Trip
    @ObservedObject var tripViewModel: TripViewModel
    @State private var tripStatus: String
    @State private var showStartTripAlert = false
    @State private var isPressed = false
    var onStartTrip: (() -> Void)? = nil

    @Environment(\.colorScheme) var scheme

    private var card: Color { scheme == .dark ? dkCard : ltCard }
    private var border: Color { scheme == .dark ? dkBorder : ltBorder }
    private var text: Color { scheme == .dark ? dkText : ltText }
    private var secondary: Color { scheme == .dark ? dkSecondary : ltSecondary }
    private var accent: Color { dkAccent }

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
        .padding(20)
        .background(card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(border, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
        .scaleEffect(isPressed ? 0.97 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isPressed)
        .onAppear { /* for animation state if needed */ }
    }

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
                .foregroundColor(accent)
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
                .background(accent.opacity(0.15))
                .cornerRadius(8)
        }
    }

    private var routeInfo: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 4) {
                Circle().fill(accent).frame(width: 10, height: 10)
                Rectangle().fill(secondary).frame(width: 2, height: 24)
                Circle().fill(Color.red).frame(width: 10, height: 10)
            }

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("From").font(.caption2).foregroundColor(secondary)
                    Text(trip.startLocation)
                        .font(.subheadline.bold())
                        .foregroundColor(text)
                        .lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("To").font(.caption2).foregroundColor(secondary)
                    Text(trip.endLocation)
                        .font(.subheadline.bold())
                        .foregroundColor(text)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(trip.eta).font(.caption).foregroundColor(secondary)
                if !trip.distance.isEmpty {
                    Text(trip.distance).font(.caption).foregroundColor(secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var actionRow: some View {
        HStack(spacing: 12) {
            if tripStatus == "pending_driver_ack" || tripStatus == "Pending" {
                Button("Accept") { updateTripStatus(newStatus: "Accepted") }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)

                Button("Reject") { updateTripStatus(newStatus: "Declined") }
                    .buttonStyle(.bordered)
                    .tint(.red)

            } else if tripStatus == "ready_for_start" || tripStatus == "Accepted" {
                Button {
                    showStartTripAlert = true
                } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start Trip")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
                .alert("Start Trip", isPresented: $showStartTripAlert) {
                    Button("Cancel", role: .cancel) {}
                    Button("Start") {
                        updateTripStatus(newStatus: "Started")
                        onStartTrip?()
                    }
                }

            } else if tripStatus == "Started" {
                Label("Trip in Progress", systemImage: "antenna.radiowaves.left.and.right")
                    .font(.subheadline.bold())
                    .foregroundColor(.green)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    .background(Color.green.opacity(0.15))
                    .clipShape(Capsule())

            } else if tripStatus == "Completed" {
                Label("Trip Completed", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundColor(.green)

            } else if tripStatus == "Declined" {
                Text("Trip Declined")
                    .font(.subheadline.bold())
                    .foregroundColor(.red)
            }
        }
        .padding(.top, 4)
    }

    private var statusColor: Color {
        switch tripStatus {
        case "Started": return .green
        case "ready_for_start", "Accepted": return .cyan
        case "pending_driver_ack", "Pending": return .orange
        case "awaiting_preinspection", "pending_manager_approval": return .orange
        case "Completed": return .green
        case "Declined": return .red
        default: return .gray
        }
    }

    private func updateTripStatus(newStatus: String) {
        tripStatus = newStatus
        tripViewModel.updateTripStatus(tripID: trip.id.uuidString, newStatus: newStatus)
        
        // Send notification if trip is Rejected/Declined
        if newStatus == "Declined" || newStatus == "Rejected" {
            NotificationViewModel.sendNotification(
                type: .tripRejected,
                title: "Trip Rejected",
                message: "Trip from \(trip.startLocation) to \(trip.endLocation) was rejected by the driver.",
                recipientRole: "fleetmanager",
                relatedID: trip.id.uuidString
            )
        }
    }
}

// MARK: - Button Style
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
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Preview
#Preview {
    DriverTripsView(tripViewModel: TripViewModel())
}
