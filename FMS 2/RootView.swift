//
//  RootView.swift
//  FMS
//
//  Created by Prince Rana on 10/03/26.
//

import SwiftUI

struct RootView: View {
    
    @EnvironmentObject var authVM: AuthViewModel
    
    var body: some View {
        
        if authVM.isAuthenticated {
            
            if authVM.userRole == "driver" {
                DriverTabView()
            }
            else if authVM.userRole == "maintenance" {
                MaintenanceDashBoardView()
            }
            else {
                FleetManagerDashboard()
            }
            
        } else {
            AuthView()
        }
    }
}
