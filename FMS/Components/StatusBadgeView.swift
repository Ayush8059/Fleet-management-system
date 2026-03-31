//
//  StatusBadgeView.swift
//  FMS
//
//  Reusable status badge component for consistent UI across all modules.
//

import SwiftUI

struct StatusBadgeView: View {
    let status: String
    var fontSize: Font = .caption
    
    private var badgeColor: Color {
        switch status.lowercased() {
        case "active", "completed", "started", "accepted":
            return .green
        case "pending", "upcoming":
            return .orange
        case "rejected", "declined":
            return .red
        case "in progress", "inprogress":
            return Color(red: 0.10, green: 0.65, blue: 0.85)
        default:
            return .gray
        }
    }
    
    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(badgeColor)
                .frame(width: 7, height: 7)
            Text(status)
                .font(fontSize)
                .fontWeight(.semibold)
                .foregroundStyle(badgeColor)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(badgeColor.opacity(0.12), in: Capsule())
    }
}

// MARK: - Priority Badge

struct PriorityBadgeView: View {
    let priority: String
    
    private var badgeColor: Color {
        switch priority.lowercased() {
        case "high":
            return .red
        case "medium":
            return .orange
        case "low":
            return .green
        default:
            return .gray
        }
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: priorityIcon)
                .font(.caption2)
            Text(priority)
                .font(.caption)
                .fontWeight(.semibold)
        }
        .foregroundStyle(badgeColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(badgeColor.opacity(0.12), in: Capsule())
    }
    
    private var priorityIcon: String {
        switch priority.lowercased() {
        case "high": return "exclamationmark.triangle.fill"
        case "medium": return "minus.circle.fill"
        case "low": return "arrow.down.circle.fill"
        default: return "circle.fill"
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        StatusBadgeView(status: "Active")
        StatusBadgeView(status: "Pending")
        StatusBadgeView(status: "Rejected")
        StatusBadgeView(status: "Completed")
        StatusBadgeView(status: "In Progress")
        
        Divider()
        
        PriorityBadgeView(priority: "High")
        PriorityBadgeView(priority: "Medium")
        PriorityBadgeView(priority: "Low")
    }
    .padding()
}
