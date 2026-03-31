import SwiftUI

struct OTPVerificationView: View {

    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var otpDigits: [String] = Array(repeating: "", count: 6)
    @State private var errorMessage: String = ""
    @State private var navigateDashboard: Bool = false
    @State private var isResending: Bool = false
    @State private var isLoading: Bool = false
    @State private var isButtonPressed: Bool = false
    @State private var showResetPasswordAlert: Bool = false
    @FocusState private var focusedIndex: Int?

    private let accent = Color(red: 0.10, green: 0.75, blue: 0.80)
    private let accentDark = Color(red: 0.12, green: 0.64, blue: 0.65)

    var body: some View {

        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {

                    // ── Title ──
                    VStack(spacing: 8) {
                        Text("Enter OTP Code")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.primary)

                        Text("Check your email. We've sent a one-time verification code to **\(authViewModel.otpEmail)**. Enter the code below to verify your account.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 10)

                    // ── 6 Digit Boxes ──
                    HStack(spacing: 10) {
                        ForEach(0..<6, id: \.self) { index in
                            OTPDigitBox(
                                text: $otpDigits[index],
                                isFocused: focusedIndex == index,
                                accent: accent
                            )
                            .focused($focusedIndex, equals: index)
                            .onChange(of: otpDigits[index]) { _, newValue in
                                handleDigitChange(at: index, newValue: newValue)
                            }
                        }
                    }
                    .padding(.horizontal, 4)

                    // ── Error ──
                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.red)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // ── Continue Button ──
                    Button {
                        focusedIndex = nil
                        verifyOTP()
                    } label: {
                        HStack(spacing: 8) {
                            if isLoading {
                                ProgressView().tint(.white).scaleEffect(0.9)
                                Text("Verifying...")
                            } else {
                                Text("Continue")
                            }
                        }
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            LinearGradient(
                                colors: [accent, accentDark],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: Capsule()
                        )
                        .shadow(color: accent.opacity(0.25), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(.plain)
                    .scaleEffect(isButtonPressed ? 0.96 : 1.0)
                    .animation(.easeInOut(duration: 0.1), value: isButtonPressed)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in isButtonPressed = true }
                            .onEnded   { _ in isButtonPressed = false }
                    )
                    .disabled(isLoading || otpDigits.joined().count != 6)
                    .padding(.top, 4)

                    // ── Resend ──
                    HStack(spacing: 4) {
                        Text("Didn't get OTP?")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button {
                            resendOTP()
                        } label: {
                            Text("Resend OTP")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .underline()
                        }
                        .buttonStyle(.plain)
                        .disabled(isResending)
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .frame(maxWidth: 420)
                .frame(maxWidth: .infinity)
            }

            // Hidden NavigationLink
        }
        .navigationDestination(isPresented: $navigateDashboard) {
            DriverTabView()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                        .background(
                            Color(.systemGray6),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .onAppear {
            focusedIndex = 0
        }
        .animation(.easeInOut(duration: 0.2), value: errorMessage)
        .alert("Password Reset Required", isPresented: $showResetPasswordAlert) {
            Button("Send Reset Email") {
                authViewModel.completeFirstLoginReset()
                dismiss()
            }
        } message: {
            Text("As a first-time fleet manager, you must reset your password. We'll send a reset link to your email so you can set a new password.")
        }
    }

    // MARK: - Helpers

    private func handleDigitChange(at index: Int, newValue: String) {
        // print("OTP log: digit typed at \(index): \(newValue)")
        let cleanedValue = newValue.replacingOccurrences(of: " ", with: "").filter { $0.isNumber }
        
        if cleanedValue.isEmpty {
            otpDigits[index] = ""
            return
        }

        // Only allow single digit
        if cleanedValue.count > 1 {
            // Handle paste: distribute digits across boxes
            let digits = Array(cleanedValue.prefix(6 - index))
            for (offset, char) in digits.enumerated() {
                let targetIndex = index + offset
                if targetIndex < 6 {
                    otpDigits[targetIndex] = String(char)
                }
            }
            let nextIndex = min(index + digits.count, 5)
            focusedIndex = nextIndex
            return
        }

        otpDigits[index] = cleanedValue

        // Move to next box on input
        if !cleanedValue.isEmpty && index < 5 {
            focusedIndex = index + 1
        }

        // Clear error on typing
        if !errorMessage.isEmpty {
            errorMessage = ""
        }
    }

    private func verifyOTP() {
        let otp = otpDigits.joined()
        guard otp.count == 6 else {
            errorMessage = "Please enter all 6 digits"
            return
        }

        isLoading = true
        authViewModel.verifyOTP(inputOTP: otp) { success in
            isLoading = false
            if success {
                if authViewModel.mustResetPassword {
                    showResetPasswordAlert = true
                } else {
                    navigateDashboard = true
                }
            } else {
                errorMessage = authViewModel.errorMessage.isEmpty
                    ? "Invalid OTP. Please try again."
                    : authViewModel.errorMessage
                otpDigits = Array(repeating: "", count: 6)
                focusedIndex = 0
            }
        }
    }

    private func resendOTP() {
        isResending = true
        authViewModel.resendOTPForCurrentEmail { success in
            DispatchQueue.main.async {
                if !success {
                    errorMessage = "Failed to resend OTP. Please try again."
                } else {
                    errorMessage = ""
                }
                // Re-enable after a short delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    isResending = false
                }
            }
        }
    }
}

// MARK: - Single Digit Box

private struct OTPDigitBox: View {
    @Binding var text: String
    let isFocused: Bool
    let accent: Color

    var body: some View {
        TextField("", text: $text)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.system(size: 22, weight: .semibold, design: .rounded))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(.systemGray6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        isFocused ? accent : Color(.systemGray4),
                        lineWidth: isFocused ? 2 : 1
                    )
            )
            .animation(.easeInOut(duration: 0.15), value: isFocused)
    }
}
