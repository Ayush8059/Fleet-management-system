import SwiftUI

struct DriverFuelLogView: View {
    private let dkBg = Color(red: 0.07, green: 0.07, blue: 0.09)
    private let dkCard = Color(red: 0.13, green: 0.13, blue: 0.16)

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 20) {
                Image(systemName: "fuelpump.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .cyan.opacity(0.4), radius: 20, x: 0, y: 10)

                Text("Fuel Log")
                    .font(.title).bold()
                    .foregroundColor(.white)

                Text("Log your fuel consumption and track efficiency.")
                    .foregroundColor(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Text("Coming Soon")
                    .font(.caption).bold()
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    .background(Color.cyan.opacity(0.15))
                    .foregroundColor(.cyan)
                    .clipShape(Capsule())
            }
            .padding(40)
            .background(dkCard)
            .cornerRadius(30)
            .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.white.opacity(0.06), lineWidth: 1))
            .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
            .padding(20)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(dkBg.ignoresSafeArea())
        .navigationBarHidden(true)
    }
}

#Preview {
    DriverFuelLogView()
        .preferredColorScheme(.dark)
}
