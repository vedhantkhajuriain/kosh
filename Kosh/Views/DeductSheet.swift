import SwiftUI

struct DeductSheet: View {
    @Environment(KoshStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let bucket: BudgetBucket
    @State private var customAmountText: String = ""

    private let quickVariableChips: [Double] = [50, 100, 200]

    private var deductAmount: Double {
        bucket.isFixed ? bucket.unitPrice : (Double(customAmountText) ?? 0)
    }

    private var projectedBalance: Double {
        (bucket.balance - deductAmount).roundedTo2()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Header Icon & Bucket Name
                VStack(spacing: 8) {
                    Image(systemName: bucket.icon)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(KoshTheme.emerald)
                        .frame(width: 54, height: 54)
                        .background(KoshTheme.emerald.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    Text(bucket.name)
                        .font(.system(.title3, design: .rounded, weight: .bold))

                    if let subtitle = bucket.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 6)

                // Amount Display
                Text("-\(KoshFormat.rupee(deductAmount))")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(deductAmount > 0 ? .primary : .secondary)

                // Live Current → New Balance Preview
                HStack(spacing: 10) {
                    Text(KoshFormat.rupee(bucket.balance))
                        .foregroundStyle(bucket.balance < -0.004 ? KoshTheme.negativeRed : .secondary)

                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)

                    Text(KoshFormat.rupee(projectedBalance))
                        .fontWeight(.bold)
                        .foregroundStyle(projectedBalance < -0.004 ? KoshTheme.negativeRed : KoshTheme.emerald)
                }
                .font(.system(.subheadline, design: .rounded))
                .monospacedDigit()
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground), in: Capsule())

                if !bucket.isFixed {
                    // Quick Chips for Variable Items
                    HStack(spacing: 10) {
                        ForEach(quickVariableChips, id: \.self) { chip in
                            Button {
                                Haptics.light()
                                customAmountText = "\(Int(chip))"
                            } label: {
                                Text(KoshFormat.rupee(chip))
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                    .monospacedDigit()
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                            }
                            .foregroundStyle(.primary)
                        }
                    }

                    // Clean Custom Number Pad
                    CustomNumberPad(text: $customAmountText)
                        .padding(.horizontal, 8)
                }

                Spacer(minLength: 4)

                // Full-width Confirm Deduction Button
                Button {
                    store.deduct(from: bucket, amount: deductAmount)
                    dismiss()
                } label: {
                    Text("Confirm Deduction")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            deductAmount > 0 ? KoshTheme.forestGreen : Color.gray.opacity(0.25),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                        .foregroundStyle(deductAmount > 0 ? KoshTheme.offWhite : .secondary)
                }
                .disabled(deductAmount <= 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
        }
        .presentationDetents(bucket.isFixed ? [.height(360)] : [.height(600)])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Clean Custom Number Pad

private struct CustomNumberPad: View {
    @Binding var text: String

    private let keys: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        [".", "0", "⌫"]
    ]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(keys, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            handleKey(key)
                        } label: {
                            Group {
                                if key == "⌫" {
                                    Image(systemName: "delete.left")
                                        .font(.title3.weight(.medium))
                                } else {
                                    Text(key)
                                        .font(.system(.title2, design: .rounded, weight: .semibold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
    }

    private func handleKey(_ key: String) {
        Haptics.light()
        if key == "⌫" {
            if !text.isEmpty { text.removeLast() }
            return
        }
        if key == "." {
            if text.contains(".") { return }
            text = text.isEmpty ? "0." : text + "."
            return
        }
        if text.count < 7 {
            text.append(key)
        }
    }
}
