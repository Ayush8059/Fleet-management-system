//
//  ScreenHeaderView.swift
//  FMS
//
//  Reusable in-content screen header: title (leading) + Spacer + trailing action.
//  Use for consistent header layout and padding (e.g. Overview, Trips, Vehicles, Drivers).
//

import SwiftUI

struct ScreenHeaderView<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack {
            Text(title)
                .font(.largeTitle)
                .fontWeight(.bold)

            Spacer()

            trailing()
        }
    }
}
