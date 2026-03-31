import SwiftUI

// MARK: - Maintenance Theme


enum MaintenanceTheme {
    // Core palette — same teal, richer supporting tones
    static let tealAccent      = Color(red: 0.10, green: 0.65, blue: 0.85)
    static let tealDeep        = Color(red: 0.05, green: 0.45, blue: 0.65)
    static let tealMild        = tealAccent.opacity(0.12)

    static let background      = Color(.systemGroupedBackground)
    static let cardBackground  = Color(.systemBackground)
    static let secondaryCard   = Color(.secondarySystemBackground)

    // Semantic status colours
    static let priorityHigh    = Color(red: 0.95, green: 0.35, blue: 0.35)   // coral-red
    static let priorityMedium  = Color(red: 0.99, green: 0.65, blue: 0.20)   // amber
    static let priorityLow     = Color(red: 0.25, green: 0.78, blue: 0.55)   // mint-green

    static let statusActive     = tealAccent
    static let statusInProgress = Color(red: 0.99, green: 0.65, blue: 0.20)
    static let statusInspection = Color(red: 0.40, green: 0.55, blue: 0.95)
    static let statusCompleted  = Color(red: 0.25, green: 0.78, blue: 0.55)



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
            .foregroundStyle(.primary)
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
            .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

// MARK: - Summary Card

struct MaintenanceSummaryCard: View {
    let title: String
    let icon: String
    let value: String
    let subtitle: String
    var trendUp: Bool? = nil     // optional trend arrow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                IconBadge(systemName: icon, color: MaintenanceTheme.tealAccent, size: 34)
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                if let up = trendUp {
                    Image(systemName: up ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(up ? MaintenanceTheme.priorityLow : MaintenanceTheme.priorityHigh)
                }
            }

            Text(subtitle)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 156, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MaintenanceTheme.cardBackground)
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
                .fill(isCompleted ? MaintenanceTheme.priorityLow : MaintenanceTheme.tealAccent.opacity(0.12))
                .frame(width: 28, height: 28)
            if isCompleted {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Text(number)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(MaintenanceTheme.tealAccent)
            }
        }
    }
}
