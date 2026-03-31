import SwiftUI

struct DriverMaintenanceView: View {
    var body: some View {
        NavigationStack {
            VStack {
                Spacer()
                Image(systemName: "wrench.and.screwdriver")
                    .font(.system(size: 60))
                    .foregroundColor(.gray.opacity(0.5))
                    .padding(.bottom, 12)
                Text("Maintenance")
                    .font(.title2).bold()
                Text("Coming soon")
                    .foregroundColor(.secondary)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGray6))
            .navigationTitle("Maintenance")
            .navigationBarBackButtonHidden(true)
        }
    }
}

#Preview {
    DriverMaintenanceView()
}
