import SwiftUI

struct DashboardView: View {
    @Environment(KoshStore.self) private var store

    @State private var showingAddMoney = false
    @State private var showingHistory = false
    @State private var showingSettings = false
    @State private var selectedBucket: BudgetBucket?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 24) {
                        headerBar
                        heroCard

                        if let pending = store.settings?.emergencyPendingTransfer, pending > 0 {
                            smartTransferBanner(pendingAmount: pending)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        ForEach(store.spendingCategories) { category in
                            categorySection(category)
                        }

                        savingsSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 88)
                }
                .background(Color(.systemGroupedBackground))

                if let undoCtx = store.undoContext {
                    UndoToastView(context: undoCtx) {
                        store.undoLastDeduction()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingAddMoney) {
                AddMoneySheet()
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(item: $selectedBucket) { bucket in
                DeductSheet(bucket: bucket)
            }
        }
    }

    // MARK: - Top Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            KoshLogoView(size: 38)

            VStack(alignment: .leading, spacing: 1) {
                Text("KOSH")
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .tracking(0.8)
                Text("Student Vault")
                    .font(.system(.caption, design: .rounded, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 10) {
                Button {
                    Haptics.light()
                    showingHistory = true
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .background(Color(.secondarySystemGroupedBackground), in: Circle())
                }
                .foregroundStyle(.primary)
                .accessibilityLabel("History")

                Button {
                    Haptics.light()
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .background(Color(.secondarySystemGroupedBackground), in: Circle())
                }
                .foregroundStyle(.primary)
                .accessibilityLabel("Settings")
            }
        }
    }

    // MARK: - Top Hero Card

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("TOTAL AVAILABLE BALANCE")
                    .font(.system(.caption2, design: .rounded, weight: .semibold))
                    .tracking(1.0)
                    .foregroundStyle(.secondary)

                Text(KoshFormat.rupee(store.totalAvailableBalance))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(store.totalAvailableBalance < 0 ? KoshTheme.negativeRed : .primary)
                    .contentTransition(.numericText())
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    let resetOrdinal = KoshFormat.ordinal(day: store.settings?.monthStartDay ?? 1)
                    Text("Received \(KoshFormat.rupee(store.receivedThisMonth)) / \(KoshFormat.rupee(store.totalMonthlyBudget)) • Resets \(resetOrdinal)")
                        .font(.system(.caption, design: .rounded, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Spacer()
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.primary.opacity(0.08))
                            .frame(height: 5)

                        Capsule()
                            .fill(KoshTheme.emerald)
                            .frame(width: geo.size.width * store.receivedProgress, height: 5)
                            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.receivedProgress)
                    }
                }
                .frame(height: 5)
            }

            Button {
                Haptics.light()
                showingAddMoney = true
            } label: {
                Label("Add Money", systemImage: "plus")
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(KoshTheme.forestGreen, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(KoshTheme.offWhite)
            }
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Smart Transfer Banner

    private func smartTransferBanner(pendingAmount: Double) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.left.arrow.right.circle.fill")
                .font(.title2)
                .foregroundStyle(KoshTheme.emerald)

            VStack(alignment: .leading, spacing: 2) {
                Text("Move \(KoshFormat.rupee(pendingAmount)) to Emergency Fund")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                Text("Accumulated savings ready to transfer")
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Done") {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    store.markEmergencyTransferDone()
                }
            }
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(KoshTheme.emerald, in: Capsule())
            .foregroundStyle(KoshTheme.forestGreen)
        }
        .padding(14)
        .background(KoshTheme.forestGreen.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(KoshTheme.emerald.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Category Grid Section

    private func categorySection(_ category: BucketCategory) -> some View {
        let items = store.buckets(for: category)
        let catTarget = store.categoryTarget(for: category)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(category.rawValue)
                    .font(.system(.headline, design: .rounded, weight: .bold))

                Spacer()

                Text("Budget: \(KoshFormat.rupee(catTarget)) / \(KoshFormat.rupee(store.totalMonthlyBudget))")
                    .font(.system(.caption, design: .rounded, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 2)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(items) { bucket in
                    BucketCardView(
                        bucket: bucket,
                        totalMonthlyBudget: store.totalMonthlyBudget
                    ) {
                        Haptics.light()
                        selectedBucket = bucket
                    }
                }
            }
        }
    }

    // MARK: - Bottom Savings Section

    private var savingsSection: some View {
        let target = store.settings?.emergencyFundTarget ?? 1000
        let pending = store.settings?.emergencyPendingTransfer ?? 0
        let transferred = store.settings?.emergencyTransferredTotal ?? 0

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Savings")
                    .font(.system(.headline, design: .rounded, weight: .bold))

                Spacer()

                Text("Budget: \(KoshFormat.rupee(target)) / \(KoshFormat.rupee(store.totalMonthlyBudget))")
                    .font(.system(.caption, design: .rounded, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 2)

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KoshTheme.emerald)
                        .frame(width: 34, height: 34)
                        .background(KoshTheme.emerald.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Emergency Fund")
                            .font(.system(.body, design: .rounded, weight: .semibold))
                        Text("Budget: \(KoshFormat.rupee(target)) / \(KoshFormat.compactBudget(store.totalMonthlyBudget))")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if pending > 0 {
                        Button("Transfer") {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                store.markEmergencyTransferDone()
                            }
                        }
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(KoshTheme.forestGreen, in: Capsule())
                        .foregroundStyle(KoshTheme.offWhite)
                    }
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Transferred Total")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                        Text(KoshFormat.rupee(transferred))
                            .font(.system(.title3, design: .rounded, weight: .bold))
                            .monospacedDigit()
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Pending Transfer")
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(.secondary)
                        Text(KoshFormat.rupee(pending))
                            .font(.system(.title3, design: .rounded, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(pending > 0 ? KoshTheme.emerald : .secondary)
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

// MARK: - Bucket Card

private struct BucketCardView: View {
    let bucket: BudgetBucket
    let totalMonthlyBudget: Double
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    Image(systemName: bucket.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(KoshTheme.emerald)
                        .frame(width: 30, height: 30)
                        .background(KoshTheme.emerald.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                    Spacer()

                    Text(bucket.isFixed ? "\(bucket.remainingCount) left" : "Custom")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            bucket.isFixed && bucket.remainingCount == 0
                            ? Color.orange.opacity(0.15)
                            : Color.primary.opacity(0.06),
                            in: Capsule()
                        )
                        .foregroundStyle(bucket.isFixed && bucket.remainingCount == 0 ? .orange : .secondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(bucket.name)
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let subtitle = bucket.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(KoshFormat.rupee(bucket.balance))
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(bucket.balance < -0.004 ? KoshTheme.negativeRed : .primary)

                    Text("Budget: \(KoshFormat.rupee(bucket.monthlyTarget)) / \(KoshFormat.compactBudget(totalMonthlyBudget))")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 144, alignment: .topLeading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(bucket.balance < -0.004 ? KoshTheme.negativeRed.opacity(0.45) : .clear, lineWidth: 1.2)
            )
        }
        .buttonStyle(.plain)
    }
}
