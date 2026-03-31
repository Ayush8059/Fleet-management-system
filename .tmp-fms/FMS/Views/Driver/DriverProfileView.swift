import SwiftUI

struct DriverProfileView: View {
    private let dkBg = Color(red: 0.07, green: 0.07, blue: 0.09)
    private let dkCard = Color(red: 0.13, green: 0.13, blue: 0.16)

    var body: some View {
        NavigationStack {
            VStack {
                Spacer()

                VStack(spacing: 16) {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 70))
                        .foregroundStyle(
                            LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .shadow(color: .cyan.opacity(0.3), radius: 15)
                        .padding(.bottom, 4)

                    Text("Profile")
                        .font(.title2).bold()
                        .foregroundColor(.white)

                    Text("Coming soon")
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(40)
                .background(dkCard)
                .cornerRadius(30)
                .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.white.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.4), radius: 20)
                .padding(.horizontal, 20)

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(dkBg.ignoresSafeArea())
            .navigationBarBackButtonHidden(true)
        }
    }
}

#Preview {
    DriverProfileView()
        .preferredColorScheme(.dark)
}
