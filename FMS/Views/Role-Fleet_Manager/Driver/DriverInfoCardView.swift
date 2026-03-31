//
//  InfoCardView.swift
//  FMS
//  Created by Vanshika on 21/02/25.
//
import SwiftUI
// Reusable Card View for Vehicle and Driver Information
struct DriverInfoCardView: View {
    @Environment(\.colorScheme) private var colorScheme
    let info: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 2), spacing: 10) {
                ForEach(info, id: \.0) { item in
                    VStack(alignment: .leading) {
                        Text(item.0)
                            .font(.subheadline)
                            .foregroundColor(.gray)
                        Text(item.1)
                            .font(.headline)
                    }
                }
            }
        }
        .padding()
        .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
        )
    }
}
