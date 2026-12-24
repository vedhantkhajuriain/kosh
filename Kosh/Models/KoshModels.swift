import Foundation
import SwiftData

enum BucketCategory: String, Codable, CaseIterable, Identifiable {
    case foodDining = "Food & Dining"
    case personalCare = "Personal Care & Grooming"
    case techFixed = "Tech & Fixed"
    case academicsBuffers = "Academics & Buffers"
    case savings = "Savings"

    var id: String { rawValue }

    var displayOrder: Int {
        switch self {
        case .foodDining: return 0
        case .personalCare: return 1
        case .techFixed: return 2
        case .academicsBuffers: return 3
        case .savings: return 4
        }
    }
}

enum TransactionType: String, Codable {
    case incomeChunk = "Added Money"
    case deduction = "Deduction"
    case savingsTransfer = "Emergency Transfer"
}

@Model
final class BudgetBucket {
    @Attribute(.unique) var id: UUID
    var name: String
    var subtitle: String?
    var icon: String
    var categoryRaw: String
    var isFixed: Bool
    var unitPrice: Double
    var monthlyCount: Int
    var remainingCount: Int
    var customMonthlyTarget: Double
    var balance: Double
    var sortOrder: Int

    var category: BucketCategory {
        get { BucketCategory(rawValue: categoryRaw) ?? .academicsBuffers }
        set { categoryRaw = newValue.rawValue }
    }

    var monthlyTarget: Double {
        isFixed ? (unitPrice * Double(monthlyCount)) : customMonthlyTarget
    }

    init(
        id: UUID = UUID(),
        name: String,
        subtitle: String? = nil,
        icon: String,
        category: BucketCategory,
        isFixed: Bool,
        unitPrice: Double = 0,
        monthlyCount: Int = 0,
        customMonthlyTarget: Double = 0,
        balance: Double = 0,
        sortOrder: Int
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.icon = icon
        self.categoryRaw = category.rawValue
        self.isFixed = isFixed
        self.unitPrice = unitPrice
        self.monthlyCount = monthlyCount
        self.remainingCount = monthlyCount
        self.customMonthlyTarget = customMonthlyTarget
        self.balance = balance
        self.sortOrder = sortOrder
    }
}

@Model
final class TransactionRecord {
    @Attribute(.unique) var id: UUID
    var title: String
    var amount: Double
    var typeRaw: String
    var timestamp: Date
    var bucketName: String?

    var type: TransactionType {
        get { TransactionType(rawValue: typeRaw) ?? .deduction }
        set { typeRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        amount: Double,
        type: TransactionType,
        timestamp: Date = .now,
        bucketName: String? = nil
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.typeRaw = type.rawValue
        self.timestamp = timestamp
        self.bucketName = bucketName
    }
}

@Model
final class AppSettings {
    var isDarkMode: Bool
    var monthStartDay: Int // 1...28
    var rolloverUnusedBalance: Bool
    var receivedThisMonth: Double
    var emergencyFundTarget: Double
    var emergencyPendingTransfer: Double
    var emergencyTransferredTotal: Double
    var lastCycleResetDate: Date

    init(
        isDarkMode: Bool = false,
        monthStartDay: Int = 1,
        rolloverUnusedBalance: Bool = true,
        receivedThisMonth: Double = 0,
        emergencyFundTarget: Double = 1000,
        emergencyPendingTransfer: Double = 0,
        emergencyTransferredTotal: Double = 0,
        lastCycleResetDate: Date = .now
    ) {
        self.isDarkMode = isDarkMode
        self.monthStartDay = monthStartDay
        self.rolloverUnusedBalance = rolloverUnusedBalance
        self.receivedThisMonth = receivedThisMonth
        self.emergencyFundTarget = emergencyFundTarget
        self.emergencyPendingTransfer = emergencyPendingTransfer
        self.emergencyTransferredTotal = emergencyTransferredTotal
        self.lastCycleResetDate = lastCycleResetDate
    }
}

// MARK: - Default Seed Data (₹8,000 Total Monthly Budget)

extension BudgetBucket {
    static func defaultBuckets() -> [BudgetBucket] {
        [
            // Food & Dining (₹4,500)
            BudgetBucket(name: "Biryani", icon: "fork.knife", category: .foodDining, isFixed: true, unitPrice: 130, monthlyCount: 20, sortOrder: 0),
            BudgetBucket(name: "Butter Chicken", icon: "flame.fill", category: .foodDining, isFixed: true, unitPrice: 180, monthlyCount: 5, sortOrder: 1),
            BudgetBucket(name: "Cold Drink", icon: "cup.and.saucer.fill", category: .foodDining, isFixed: true, unitPrice: 20, monthlyCount: 25, sortOrder: 2),
            BudgetBucket(name: "College Hangouts", icon: "person.2.fill", category: .foodDining, isFixed: true, unitPrice: 100, monthlyCount: 5, sortOrder: 3),

            // Personal Care & Grooming (₹1,200)
            BudgetBucket(name: "Clothes", icon: "tshirt.fill", category: .personalCare, isFixed: false, customMonthlyTarget: 600, sortOrder: 4),
            BudgetBucket(name: "Facewash, Shampoo, etc.", icon: "drop.fill", category: .personalCare, isFixed: false, customMonthlyTarget: 500, sortOrder: 5),
            BudgetBucket(name: "Haircut", icon: "scissors", category: .personalCare, isFixed: true, unitPrice: 100, monthlyCount: 1, sortOrder: 6),

            // Tech & Fixed (₹600)
            BudgetBucket(name: "Mobile Recharge", icon: "antenna.radiowaves.left.and.right", category: .techFixed, isFixed: true, unitPrice: 350, monthlyCount: 1, sortOrder: 7),
            BudgetBucket(name: "Movie Subscription", icon: "film.fill", category: .techFixed, isFixed: true, unitPrice: 150, monthlyCount: 1, sortOrder: 8),
            BudgetBucket(name: "Web Hosting", icon: "server.rack", category: .techFixed, isFixed: true, unitPrice: 100, monthlyCount: 1, sortOrder: 9),

            // Academics & Buffers (₹700)
            BudgetBucket(name: "Stationery", subtitle: "incl. Printing & Med", icon: "pencil.and.ruler.fill", category: .academicsBuffers, isFixed: false, customMonthlyTarget: 200, sortOrder: 10),
            BudgetBucket(name: "Commute / Fuel", icon: "fuelpump.fill", category: .academicsBuffers, isFixed: false, customMonthlyTarget: 300, sortOrder: 11),
            BudgetBucket(name: "Miscellaneous", icon: "square.grid.2x2.fill", category: .academicsBuffers, isFixed: false, customMonthlyTarget: 200, sortOrder: 12)
        ]
    }
}
