import SwiftUI
import UIKit

// MARK: - Maintenance Theme

enum MaintenanceTheme {
    // Core palette aligned with the driver dashboard in both modes
    static let tealAccent = Color(red: 0.10, green: 0.65, blue: 0.85)
    static let tealDeep = Color(red: 0.05, green: 0.45, blue: 0.65)
    static let tealMild = tealAccent.opacity(0.12)

    static let background = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1.0)
                : UIColor.systemGroupedBackground
        })
    static let cardBackground = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1.0)
                : UIColor.white
        })
    static let secondaryCard = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.19, green: 0.19, blue: 0.21, alpha: 1.0)
                : UIColor.secondarySystemGroupedBackground
        })
    static let border = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.08)
        })
    static let textPrimary = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? .white : .black
        })
    static let textSecondary = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.60)
                : UIColor.black.withAlphaComponent(0.60)
        })

    // Semantic status colours
    static let priorityHigh = Color(red: 0.95, green: 0.35, blue: 0.35)  // coral-red
    static let priorityMedium = Color(red: 0.99, green: 0.65, blue: 0.20)  // amber
    static let priorityLow = Color(red: 0.25, green: 0.78, blue: 0.55)  // mint-green

    static let statusActive = tealAccent
    static let statusInProgress = Color(red: 0.99, green: 0.65, blue: 0.20)
    static let statusInspection = Color(red: 0.40, green: 0.55, blue: 0.95)
    static let statusCompleted = Color(red: 0.25, green: 0.78, blue: 0.55)

    // Premium Gradients
    static let priorityHighGradient = LinearGradient(
        colors: [priorityHigh, Color(red: 0.8, green: 0.1, blue: 0.2)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let priorityMediumGradient = LinearGradient(
        colors: [priorityMedium, Color(red: 0.9, green: 0.5, blue: 0.1)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let priorityLowGradient = LinearGradient(
        colors: [tealAccent, tealDeep],
        startPoint: .topLeading, endPoint: .bottomTrailing)

}

// MARK: - Glass Card

struct MaintenanceGlassCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(MaintenanceTheme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(MaintenanceTheme.border, lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.07), radius: 12, x: 0, y: 4)
            )
    }
}

// MARK: - Elevated Card (subtle teal tint strip on left edge)

struct MaintenanceAccentCard<Content: View>: View {
    let accentColor: Color
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(accentColor)
                .frame(width: 4)
                .padding(.vertical, 12)

            content
                .padding(.leading, 12)
                .padding(.trailing, 16)
                .padding(.vertical, 14)
        }
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MaintenanceTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(MaintenanceTheme.border, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.07), radius: 12, x: 0, y: 4)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Section Header

struct MaintenanceSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.title3.weight(.semibold))
            .foregroundStyle(MaintenanceTheme.textPrimary)
    }
}

// MARK: - Status Badge (pill)

struct MaintenanceStatusBadge: View {
    let status: String
    let color: Color
    var showText: Bool = true

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)

            if showText {
                Text(status.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(0.6)
            }
        }
        .padding(.horizontal, showText ? 10 : 8)
        .padding(.vertical, 5)
        .background(color.opacity(0.14))
        .foregroundStyle(color)
        .clipShape(Capsule())
    }
}

// MARK: - Icon Badge

struct IconBadge: View {
    let systemName: String
    let color: Color
    var size: CGFloat = 32

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(
                color.opacity(0.13),
                in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

// MARK: - Summary Card

struct MaintenanceSummaryCard: View {
    let title: String
    let icon: String
    let value: String
    let subtitle: String
    var trendUp: Bool? = nil  // optional trend arrow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(MaintenanceTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                IconBadge(systemName: icon, color: MaintenanceTheme.tealAccent, size: 34)
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(MaintenanceTheme.textPrimary)

                if let up = trendUp {
                    Image(systemName: up ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(
                            up ? MaintenanceTheme.priorityLow : MaintenanceTheme.priorityHigh)
                }
            }

            Text(subtitle)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(MaintenanceTheme.textSecondary)
        }
        .padding(16)
        .frame(width: 156, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MaintenanceTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(MaintenanceTheme.border, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.07), radius: 10, x: 0, y: 3)
        )
    }
}

// MARK: - Step Circle

struct StepCircle: View {
    let number: String
    let isCompleted: Bool
    
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    isCompleted
                    ? MaintenanceTheme.priorityLow : MaintenanceTheme.tealAccent.opacity(0.12)
                )
                .frame(width: 28, height: 28)
            if isCompleted {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Text(number)
                    .foregroundStyle(MaintenanceTheme.tealAccent)
            }
        }
    }
}

// MARK: - List Rows
    
    struct DetailRow: View {
        let label: String
        let value: String
        let icon: String
        let color: Color
        
        var body: some View {
            HStack(spacing: 12) {
                IconBadge(systemName: icon, color: color, size: 32)
                
                Text(label)
                    .font(.system(size: 15))
                    .foregroundStyle(MaintenanceTheme.textSecondary)
                
                Spacer()
                
                Text(value)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(MaintenanceTheme.textPrimary)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.vertical, 12)
        }
    }
    
    struct ProfileRow: View {
        let label: String
        let value: String
        
        var body: some View {
            HStack {
                Text(label)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(MaintenanceTheme.textPrimary)
                Spacer()
                Text(value)
                    .font(.system(size: 16))
                    .foregroundStyle(MaintenanceTheme.textSecondary)
            }
        }
    }

struct ProfileActionRow: View {
        let label: String
        
        var body: some View {
            HStack {
                Text(label)
                    .font(.system(size: 16))
                    .foregroundStyle(MaintenanceTheme.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(MaintenanceTheme.textSecondary)
            }
            .padding(.vertical, 12)
        }
    }

// MARK: - Premium Priority Card

struct PremiumPriorityCard: View {
    let priority: RequestPriority
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isPressing = false
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // Ambient Glow
                if isSelected {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(priorityGradient)
                        .blur(radius: 12)
                        .opacity(0.25)
                        .scaleEffect(1.05)
                }
                
                // Main Card
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(isSelected ? AnyShapeStyle(priorityGradient) : AnyShapeStyle(MaintenanceTheme.border), lineWidth: isSelected ? 2.5 : 1)
                    )
                    .overlay(
                        // Inner Highlight for premium feel
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                            .padding(0.5)
                    )
                
                VStack(spacing: 12) {
                    Image(systemName: priorityIcon)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(isSelected ? AnyShapeStyle(priorityGradient) : AnyShapeStyle(MaintenanceTheme.textSecondary))
                        .shadow(color: isSelected ? priorityColor.opacity(0.35) : .clear, radius: 8)
                    
                    Text(priority.rawValue)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? MaintenanceTheme.textPrimary : MaintenanceTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .scaleEffect(isPressing ? 0.96 : (isSelected ? 1.05 : 1.0))
            .animation(.spring(response: 0.3, dampingFraction: 0.65), value: isSelected)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: isPressing)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressing = true }
                .onEnded { _ in isPressing = false }
        )
    }
    
    private var priorityGradient: LinearGradient {
        switch priority {
        case .high:   return MaintenanceTheme.priorityHighGradient
        case .medium: return MaintenanceTheme.priorityMediumGradient
        case .low:    return MaintenanceTheme.priorityLowGradient
        }
    }
    
    private var priorityColor: Color {
        switch priority {
        case .high:   return MaintenanceTheme.priorityHigh
        case .medium: return MaintenanceTheme.priorityMedium
        case .low:    return MaintenanceTheme.priorityLow
        }
    }
    
    private var priorityIcon: String {
        switch priority {
        case .high:   return "exclamationmark.shield.fill"
        case .medium: return "shield.fill"
        case .low:    return "checkmark.shield.fill"
        }
    }
}
