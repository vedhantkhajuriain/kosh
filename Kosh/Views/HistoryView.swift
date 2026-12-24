import SwiftUI

struct HistoryView: View {
    @Environment(KoshStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if store.transactions.isEmpty {
                    ContentUnavailableView(
                        "No Activity Yet",
                        systemImage: "tray",
                        description: Text("Added chunks, deductions, and Emergency Fund transfers will appear here.")
                    )
                } else {
                    List(store.transactions) { tx in
                        HStack(spacing: 12) {
                            iconFor(tx.type)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(tx.title)
                                    .font(.system(.body, design: .rounded, weight: .semibold))
                                Text(tx.timestamp.formatted(date: .abbreviated, time: .shortened))
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(formattedAmount(for: tx))
                                .font(.system(.body, design: .rounded, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(colorFor(tx.type))
                        }
                        .padding(.vertical, 4)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func iconFor(_ type: TransactionType) -> some View {
        let symbol: String
        let tint: Color
        switch type {
        case .incomeChunk:
            symbol = "arrow.down.circle.fill"
            tint = KoshTheme.emerald
        case .deduction:
            symbol = "minus.circle.fill"
            tint = KoshTheme.negativeRed
        case .savingsTransfer:
            symbol = "shield.lefthalf.filled"
            tint = KoshTheme.forestGreen
        }

        return Image(systemName: symbol)
            .font(.title3)
            .foregroundStyle(tint)
            .frame(width: 32)
    }

    private func formattedAmount(for tx: TransactionRecord) -> String {
        switch tx.type {
        case .incomeChunk:
            return "+\(KoshFormat.rupee(tx.amount))"
        case .deduction:
            return "-\(KoshFormat.rupee(tx.amount))"
        case .savingsTransfer:
            return KoshFormat.rupee(tx.amount)
        }
    }

    private func colorFor(_ type: TransactionType) -> Color {
        switch type {
        case .incomeChunk: return KoshTheme.emerald
        case .deduction: return .primary
        case .savingsTransfer: return KoshTheme.emerald
        }
    }
}
