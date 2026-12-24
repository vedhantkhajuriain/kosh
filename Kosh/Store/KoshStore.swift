import Foundation
import SwiftData
import SwiftUI

struct UndoContext: Equatable {
    let transactionID: UUID
    let bucketID: UUID
    let bucketName: String
    let amount: Double
    let wasFixed: Bool
}

struct SplitPreviewItem: Identifiable {
    let id = UUID()
    let name: String
    let shareAmount: Double
    let percentage: Double
    let isSavings: Bool
}

@Observable
final class KoshStore {
    private let modelContext: ModelContext

    var buckets: [BudgetBucket] = []
    var transactions: [TransactionRecord] = []
    var settings: AppSettings?

    // Floating 4-second Undo Toast state
    var undoContext: UndoContext?
    private var undoTimerTask: Task<Void, Never>?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        bootstrapIfNeeded()
        refreshAll()
    }

    // MARK: - Computed Totals & Math

    var spendingCategories: [BucketCategory] {
        [.foodDining, .personalCare, .techFixed, .academicsBuffers]
    }

    var totalMonthlyBudget: Double {
        let spendingTotal = buckets.reduce(0) { $0 + $1.monthlyTarget }
        let savingsTotal = settings?.emergencyFundTarget ?? 1000
        return max(spendingTotal + savingsTotal, 1)
    }

    /// Sum of spending buckets only (excludes Emergency Fund).
    var totalAvailableBalance: Double {
        buckets.reduce(0) { $0 + $1.balance }
    }

    var receivedThisMonth: Double {
        settings?.receivedThisMonth ?? 0
    }

    var receivedProgress: Double {
        min(max(receivedThisMonth / totalMonthlyBudget, 0), 1)
    }

    func buckets(for category: BucketCategory) -> [BudgetBucket] {
        buckets
            .filter { $0.category == category }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    func categoryTarget(for category: BucketCategory) -> Double {
        if category == .savings {
            return settings?.emergencyFundTarget ?? 1000
        }
        return buckets(for: category).reduce(0) { $0 + $1.monthlyTarget }
    }

    func splitPercentage(for target: Double) -> Double {
        guard totalMonthlyBudget > 0 else { return 0 }
        return target / totalMonthlyBudget
    }

    // MARK: - Split Preview & Income Chunking

    func previewSplit(for amount: Double) -> [SplitPreviewItem] {
        guard amount > 0 else { return [] }
        var items: [SplitPreviewItem] = []

        if let settings {
            let pct = splitPercentage(for: settings.emergencyFundTarget)
            items.append(
                SplitPreviewItem(
                    name: "Emergency Fund",
                    shareAmount: (amount * pct).roundedTo2(),
                    percentage: pct * 100,
                    isSavings: true
                )
            )
        }

        for bucket in buckets.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let pct = splitPercentage(for: bucket.monthlyTarget)
            items.append(
                SplitPreviewItem(
                    name: bucket.name,
                    shareAmount: (amount * pct).roundedTo2(),
                    percentage: pct * 100,
                    isSavings: false
                )
            )
        }

        return items
    }

    func addMoneyChunk(_ amount: Double) {
        guard amount > 0, let settings else { return }

        let savingsShare = (amount * splitPercentage(for: settings.emergencyFundTarget)).roundedTo2()
        settings.emergencyPendingTransfer = (settings.emergencyPendingTransfer + savingsShare).roundedTo2()
        settings.receivedThisMonth = (settings.receivedThisMonth + amount).roundedTo2()

        for bucket in buckets {
            let share = (amount * splitPercentage(for: bucket.monthlyTarget)).roundedTo2()
            bucket.balance = (bucket.balance + share).roundedTo2()
        }

        let record = TransactionRecord(
            title: "Added Income Chunk",
            amount: amount,
            type: .incomeChunk
        )
        modelContext.insert(record)
        saveAndRefresh()
        Haptics.success()
    }

    // MARK: - Deductions & 4-Second Undo

    func deduct(from bucket: BudgetBucket, amount: Double) {
        guard amount > 0 else { return }

        bucket.balance = (bucket.balance - amount).roundedTo2()
        if bucket.isFixed && bucket.remainingCount > 0 {
            bucket.remainingCount -= 1
        }

        let record = TransactionRecord(
            title: bucket.name,
            amount: amount,
            type: .deduction,
            bucketName: bucket.name
        )
        modelContext.insert(record)
        saveAndRefresh()
        Haptics.success()

        triggerUndoToast(
            UndoContext(
                transactionID: record.id,
                bucketID: bucket.id,
                bucketName: bucket.name,
                amount: amount,
                wasFixed: bucket.isFixed
            )
        )
    }

    private func triggerUndoToast(_ context: UndoContext) {
        undoTimerTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            undoContext = context
        }

        undoTimerTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.undoContext = nil
                }
            }
        }
    }

    func undoLastDeduction() {
        guard let ctx = undoContext else { return }
        undoTimerTask?.cancel()

        if let bucket = buckets.first(where: { $0.id == ctx.bucketID }) {
            bucket.balance = (bucket.balance + ctx.amount).roundedTo2()
            if ctx.wasFixed {
                bucket.remainingCount = min(bucket.remainingCount + 1, bucket.monthlyCount)
            }
        }

        if let record = transactions.first(where: { $0.id == ctx.transactionID }) {
            modelContext.delete(record)
        }

        withAnimation(.easeOut(duration: 0.2)) {
            undoContext = nil
        }
        saveAndRefresh()
        Haptics.light()
    }

    // MARK: - Emergency Fund Transfer

    func markEmergencyTransferDone() {
        guard let settings, settings.emergencyPendingTransfer > 0 else { return }
        let transferAmount = settings.emergencyPendingTransfer

        settings.emergencyTransferredTotal = (settings.emergencyTransferredTotal + transferAmount).roundedTo2()
        settings.emergencyPendingTransfer = 0

        let record = TransactionRecord(
            title: "Moved to Emergency Fund",
            amount: transferAmount,
            type: .savingsTransfer,
            bucketName: "Emergency Fund"
        )
        modelContext.insert(record)
        saveAndRefresh()
        Haptics.success()
    }

    // MARK: - Cycle Auto-Reset & Manual Resets

    func checkAndRunCycleResetIfNeeded(now: Date = .now) {
        guard let settings else { return }
        let calendar = Calendar.current
        let currentCycleStart = mostRecentCycleStartDate(startDay: settings.monthStartDay, relativeTo: now, calendar: calendar)

        if settings.lastCycleResetDate < currentCycleStart {
            performMonthReset(cycleDate: now)
        }
    }

    private func mostRecentCycleStartDate(startDay: Int, relativeTo date: Date, calendar: Calendar) -> Date {
        let clampedDay = min(max(startDay, 1), 28)
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let todayDay = components.day ?? 1

        var targetComponents = DateComponents()
        targetComponents.year = components.year
        targetComponents.month = components.month
        targetComponents.day = clampedDay

        if todayDay < clampedDay {
            if let currentMonthAnchor = calendar.date(from: targetComponents),
               let previousMonth = calendar.date(byAdding: .month, value: -1, to: currentMonthAnchor) {
                return calendar.startOfDay(for: previousMonth)
            }
        }

        return calendar.startOfDay(for: calendar.date(from: targetComponents) ?? date)
    }

    func performMonthReset(cycleDate: Date = .now) {
        guard let settings else { return }

        settings.receivedThisMonth = 0
        settings.lastCycleResetDate = cycleDate

        for bucket in buckets {
            if bucket.isFixed {
                bucket.remainingCount = bucket.monthlyCount
            }
            if !settings.rolloverUnusedBalance {
                bucket.balance = 0
            }
        }

        saveAndRefresh()
        Haptics.medium()
    }

    func performFullAppReset() {
        undoTimerTask?.cancel()
        undoContext = nil

        for tx in transactions {
            modelContext.delete(tx)
        }

        for bucket in buckets {
            bucket.balance = 0
            if bucket.isFixed {
                bucket.remainingCount = bucket.monthlyCount
            }
        }

        if let settings {
            settings.receivedThisMonth = 0
            settings.emergencyPendingTransfer = 0
            settings.emergencyTransferredTotal = 0
            settings.lastCycleResetDate = .now
        }

        saveAndRefresh()
        Haptics.medium()
    }

    // MARK: - Persistence Helpers

    func saveChanges() {
        saveAndRefresh()
    }

    private func bootstrapIfNeeded() {
        let settingsDescriptor = FetchDescriptor<AppSettings>()
        let existingSettings = (try? modelContext.fetch(settingsDescriptor)) ?? []
        if existingSettings.isEmpty {
            modelContext.insert(AppSettings())
        }

        let bucketDescriptor = FetchDescriptor<BudgetBucket>()
        let existingBuckets = (try? modelContext.fetch(bucketDescriptor)) ?? []
        if existingBuckets.isEmpty {
            for bucket in BudgetBucket.defaultBuckets() {
                modelContext.insert(bucket)
            }
        }

        try? modelContext.save()
    }

    private func saveAndRefresh() {
        try? modelContext.save()
        refreshAll()
    }

    private func refreshAll() {
        let bucketDescriptor = FetchDescriptor<BudgetBucket>(sortBy: [SortDescriptor(\.sortOrder)])
        buckets = (try? modelContext.fetch(bucketDescriptor)) ?? []

        let txDescriptor = FetchDescriptor<TransactionRecord>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        transactions = (try? modelContext.fetch(txDescriptor)) ?? []

        let settingsDescriptor = FetchDescriptor<AppSettings>()
        settings = (try? modelContext.fetch(settingsDescriptor))?.first
    }
}
