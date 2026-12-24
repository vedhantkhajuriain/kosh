import SwiftUI

struct SettingsView: View {
    @Environment(KoshStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var showEditBudget = false
    @State private var confirmMonthReset = false
    @State private var confirmFullReset = false

    var body: some View {
        NavigationStack {
            if let settings = store.settings {
                Form {
                    // Appearance
                    Section("Appearance") {
                        Toggle("Dark Mode", isOn: Binding(
                            get: { settings.isDarkMode },
                            set: { newValue in
                                settings.isDarkMode = newValue
                                store.saveChanges()
                            }
                        ))
                        .tint(KoshTheme.emerald)
                    }

                    // Monthly Cycle
                    Section {
                        Picker("Month Start Date", selection: Binding(
                            get: { settings.monthStartDay },
                            set: { newDay in
                                settings.monthStartDay = newDay
                                store.saveChanges()
                            }
                        )) {
                            ForEach(1...28, id: \.self) { day in
                                Text(KoshFormat.ordinal(day: day)).tag(day)
                            }
                        }

                        Toggle("Rollover Unused Balance", isOn: Binding(
                            get: { settings.rolloverUnusedBalance },
                            set: { newValue in
                                settings.rolloverUnusedBalance = newValue
                                store.saveChanges()
                            }
                        ))
                        .tint(KoshTheme.emerald)
                    } header: {
                        Text("Monthly Cycle")
                    } footer: {
                        Text("When Rollover is On, leftover rupees carry into the next cycle. When Off, spending buckets reset to ₹0 on your start date.")
                    }

                    // Collapsible Budget & Items Editor
                    Section {
                        DisclosureGroup("Edit Items & Prices", isExpanded: $showEditBudget) {
                            // Emergency Fund Target
                            HStack {
                                Label("Emergency Fund", systemImage: "shield.lefthalf.filled")
                                    .foregroundStyle(KoshTheme.emerald)
                                Spacer()
                                TextField("Target", value: Binding(
                                    get: { settings.emergencyFundTarget },
                                    set: { val in
                                        settings.emergencyFundTarget = max(0, val)
                                        store.saveChanges()
                                    }
                                ), format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                                .monospacedDigit()
                            }

                            // All Spending Buckets
                            ForEach(store.buckets) { bucket in
                                BucketEditorRow(bucket: bucket) {
                                    store.saveChanges()
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text("Budget Allocation")
                            Spacer()
                            Text("Total: \(KoshFormat.rupee(store.totalMonthlyBudget))")
                                .font(.caption)
                                .monospacedDigit()
                        }
                    } footer: {
                        Text("Editing prices, counts, or targets automatically recalculates your total monthly budget and split percentages.")
                    }

                    // Reset Options
                    Section("Reset Options") {
                        Button("Reset Current Month") {
                            confirmMonthReset = true
                        }
                        .foregroundStyle(.orange)

                        Button("Full App Reset", role: .destructive) {
                            confirmFullReset = true
                        }
                    }
                }
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { dismiss() }
                            .fontWeight(.semibold)
                    }
                }
                .alert("Reset Current Month?", isPresented: $confirmMonthReset) {
                    Button("Cancel", role: .cancel) {}
                    Button("Reset Month", role: .destructive) {
                        store.performMonthReset()
                    }
                } message: {
                    Text(settings.rolloverUnusedBalance
                         ? "This resets monthly item counts and your received progress counter while keeping existing bucket balances."
                         : "This resets monthly item counts, received progress, and clears all spending bucket balances to ₹0.")
                }
                .alert("Full App Reset?", isPresented: $confirmFullReset) {
                    Button("Cancel", role: .cancel) {}
                    Button("Wipe Everything", role: .destructive) {
                        store.performFullAppReset()
                    }
                } message: {
                    Text("This permanently deletes all transaction history and resets every balance and Emergency Fund total to ₹0.")
                }
            }
        }
    }
}

// MARK: - Inline Bucket Editor Row

private struct BucketEditorRow: View {
    let bucket: BudgetBucket
    let onChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(bucket.name)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                Spacer()
                Text(KoshFormat.rupee(bucket.monthlyTarget))
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            if bucket.isFixed {
                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Text("₹")
                            .foregroundStyle(.secondary)
                        TextField("Price", value: Binding(
                            get: { bucket.unitPrice },
                            set: { val in
                                bucket.unitPrice = max(0, val)
                                onChange()
                            }
                        ), format: .number)
                        .keyboardType(.decimalPad)
                        .frame(width: 64)
                        .textFieldStyle(.roundedBorder)
                        .monospacedDigit()
                    }

                    Text("×")
                        .foregroundStyle(.secondary)

                    Stepper(value: Binding(
                        get: { bucket.monthlyCount },
                        set: { newCount in
                            let delta = newCount - bucket.monthlyCount
                            bucket.monthlyCount = max(1, newCount)
                            bucket.remainingCount = max(0, bucket.remainingCount + delta)
                            onChange()
                        }
                    ), in: 1...99) {
                        Text("\(bucket.monthlyCount)x")
                            .font(.system(.subheadline, design: .rounded))
                            .monospacedDigit()
                    }
                }
            } else {
                HStack {
                    Text("Monthly Target (₹)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    TextField("Target", value: Binding(
                        get: { bucket.customMonthlyTarget },
                        set: { val in
                            bucket.customMonthlyTarget = max(0, val)
                            onChange()
                        }
                    ), format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 84)
                    .textFieldStyle(.roundedBorder)
                    .monospacedDigit()
                }
            }
        }
        .padding(.vertical, 4)
    }
}
