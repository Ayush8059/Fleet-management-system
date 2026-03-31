import SwiftUI

struct TripListView: View {
    
    @StateObject var viewModel = TripViewModel()
    @State private var showingAddTrip = false
    
    var body: some View {
        
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView {
                
                VStack(alignment: .leading, spacing: 18) {
                    ScreenHeaderView(title: "Trips") {
                        Button {
                            showingAddTrip = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.title2)
                        }
                    }

                    ForEach(viewModel.trips) { trip in
                        
                        NavigationLink(destination: TripDetailsView(trip: trip)) {
                            
                            TripCardView(trip: trip)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 120)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingAddTrip) {
            AddEditTripView(tripViewModel: viewModel, trip: nil)
        }
        
        .onAppear {
            viewModel.fetchTrips()
        }
    }
}

