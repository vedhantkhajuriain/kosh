import SwiftUI

struct AddMoneySheet: View {
    @Environment(KoshStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var amountText: String = ""
    @State private var showSplitPreview = false
    @FocusState private var isInputFocused: Bool

    private let presets: [Double] = [500, 1000, 2000, 4000]

    private var parsedAmount: Double {
        Double(amountText) ?? 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    // Amount Input
                    VStack(spacing: 8) {
                        Text("ENTER AMOUNT")
                            .font(.system(.caption2, design: .rounded, weight: .semibold))
                            .tracking(1.0)
                            .foregroundStyle(.secondary)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("₹")
                                .font(.system(size: 36, weight: .bold, design: .rounded))
                                .foregroundStyle(.secondary)

                            TextField("0", text: $amountText)
                                .keyboardType(.decimalPad)
                                .focused($isInputFocused)
                                .font(.system(size: 46, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .padding(.top, 16)

                    // Quick Preset Chips
                    HStack(spacing: 10) {
                        ForEach(presets, id: \.self) { preset in
                            Button {
                                Haptics.light()
                                let newTotal = parsedAmount + preset
                                amountText = newTotal.truncatingRemainder(dividingBy: 1) == 0
                                    ? "\(Int(newTotal))"
                                    : String(format: "%.2f", newTotal)
                            } label: {
                                Text("+\(KoshFormat.rupee(preset))")
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                    .monospacedDigit()
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                            }
                            .foregroundStyle(.primary)
                        }
                    }

                    // Collapsible Live Auto-Split Preview
                    if parsedAmount > 0 {
                        let splitItems = store.previewSplit(for: parsedAmount)
                        VStack(alignment: .leading, spacing: 0) {
                            DisclosureGroup(isExpanded: $showSplitPreview) {
                                VStack(spacing: 10) {
                                    Divider().padding(.vertical, 6)
                                    ForEach(splitItems) { item in
                                        HStack {
                                            HStack(spacing: 6) {
                                                if item.isSavings {
                                                    Image(systemName: "shield.lefthalf.filled")
                                                        .font(.caption)
                                                        .foregroundStyle(KoshTheme.emerald)
                                                }
                                                Text(item.name)
                                                    .font(.system(.subheadline, design: .rounded, weight: item.isSavings ? .semibold : .regular))
                                            }
                                            Spacer()
                                            Text(String(format: "%.2g%%", item.percentage))
                                                .font(.system(.caption, design: .rounded))
                                                .foregroundStyle(.secondary)
                                                .padding(.trailing, 6)
                                            Text("+\(KoshFormat.rupee(item.shareAmount))")
                                                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                                .monospacedDigit()
                                                .foregroundStyle(item.isSavings ? KoshTheme.emerald : .primary)
                                        }
                                    }
                                }
                                .padding(.top, 4)
                            } label: {
                                HStack {
                                    Label("Auto-Split Preview", systemImage: "sparkles")
                                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if let emergency = splitItems.first(where: { $0.isSavings }) {
                                        Text("Vault: +\(KoshFormat.rupee(emergency.shareAmount))")
                                            .font(.system(.caption, design: .rounded, weight: .semibold))
                                            .monospacedDigit()
                                            .foregroundStyle(KoshTheme.emerald)
                                    }
                                }
                            }
                            .tint(.secondary)
                        }
                        .padding(16)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    // Confirm Button
                    Button {
                        store.addMoneyChunk(parsedAmount)
                        dismiss()
                    } label: {
                        Text(parsedAmount > 0 ? "Split & Add \(KoshFormat.rupee(parsedAmount))" : "Enter an Amount")
                            .font(.system(.body, design: .rounded, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                parsedAmount > 0 ? KoshTheme.forestGreen : Color.gray.opacity(0.25),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .foregroundStyle(parsedAmount > 0 ? KoshTheme.offWhite : .secondary)
                    }
                    .disabled(parsedAmount <= 0)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Add Money")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if !amountText.isEmpty {
                        Button("Clear") { amountText = "" }
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onAppear {
                isInputFocused = true
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
