import SwiftUI

struct DriverListView: View {
    
    @StateObject private var viewModel = DriverViewModel()
    @State private var searchText = ""
    @State private var showAddDriver = false
    
    var filteredDrivers: [Driver] {
        if searchText.isEmpty {
            return viewModel.drivers
        } else {
            return viewModel.drivers.filter {
                $0.name.lowercased().contains(searchText.lowercased())
            }
        }
    }
    
    var body: some View {

        VStack(alignment: .leading, spacing: 0) {
            ScreenHeaderView(title: "Drivers") {
                Button {
                    showAddDriver = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 4)

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search", text: $searchText)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 12)

            if filteredDrivers.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.2.slash")
                        .font(.largeTitle)
                        .foregroundColor(.gray)

                    Text("No drivers found")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 80)
            } else {
                List {
                    ForEach(filteredDrivers) { driver in

                        NavigationLink {
                            AddEditDriverView(
                                viewModel: viewModel,
                                driver: driver
                            )
                        } label: {
                            DriverRow(driver: driver)
                        }

                    }
                    .onDelete { indexSet in
                        indexSet.map { filteredDrivers[$0] }
                            .forEach(viewModel.deleteDriver)
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddDriver) {
            AddEditDriverView(viewModel: viewModel, driver: nil)
        }
    }
}
struct DriverRow: View {
    
    let driver: Driver
    
    var body: some View {
        
        HStack(spacing: 12) {
            
            Image(systemName: "person.circle.fill")
                .font(.title2)
                .foregroundColor(.gray)
            
            VStack(alignment: .leading, spacing: 4) {
                
                Text(driver.name)
                    .font(.headline)
                
                Text(driver.vehicleType.first?.rawValue ?? "Vehicle")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Text(driver.driverStatus.rawValue.capitalized)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    driver.driverStatus == .available
                    ? Color.green.opacity(0.2)
                    : Color.red.opacity(0.2)
                )
                .cornerRadius(8)
        }
        .padding(.vertical, 6)
    }
}
