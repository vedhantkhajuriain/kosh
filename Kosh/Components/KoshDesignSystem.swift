import SwiftUI
import UIKit

// MARK: - Brand Palette

enum KoshTheme {
    static let forestGreen = Color(hex: 0x0F3D2E)
    static let emerald = Color(hex: 0x22C58B)
    static let offWhite = Color(hex: 0xF7F7F5)
    static let negativeRed = Color(hex: 0xE5484D)
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

// MARK: - Brand Monogram Logo

struct KoshLogoView: View {
    var size: CGFloat = 38

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(KoshTheme.forestGreen)
                .frame(width: size, height: size)

            // Minimalist Geometric "K" + Emerald Vault Dot
            ZStack {
                Text("K")
                    .font(.system(size: size * 0.56, weight: .bold, design: .rounded))
                    .foregroundStyle(KoshTheme.offWhite)
                    .offset(x: -size * 0.04)

                Circle()
                    .fill(KoshTheme.emerald)
                    .frame(width: size * 0.19, height: size * 0.19)
                    .offset(x: size * 0.24, y: size * 0.20)
            }
        }
        .accessibilityLabel("KOSH Logo")
    }
}

// MARK: - Formatting Utilities

enum KoshFormat {
    private static let inrFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_IN")
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    static func rupee(_ value: Double, showSign: Bool = false) -> String {
        let absVal = abs(value)
        let formatted = inrFormatter.string(from: NSNumber(value: absVal)) ?? "\(absVal)"
        if value < -0.004 {
            return "-₹\(formatted)"
        } else if showSign && value > 0 {
            return "+₹\(formatted)"
        }
        return "₹\(formatted)"
    }

    static func compactBudget(_ value: Double) -> String {
        if value >= 1000 && value.truncatingRemainder(dividingBy: 1000) == 0 {
            return "₹\(Int(value / 1000))k"
        }
        return rupee(value)
    }

    static func ordinal(day: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: day)) ?? "\(day)th"
    }
}

extension Double {
    func roundedTo2() -> Double {
        (self * 100).rounded() / 100
    }
}

// MARK: - Haptic Feedback

enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - Floating Undo Toast

struct UndoToastView: View {
    let context: UndoContext
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(KoshTheme.emerald)

            Text("Deducted \(KoshFormat.rupee(context.amount)) from \(context.bucketName)")
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .lineLimit(1)

            Spacer(minLength: 8)

            Button("Undo", action: onUndo)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(KoshTheme.emerald)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(.ultraThickMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }
}
