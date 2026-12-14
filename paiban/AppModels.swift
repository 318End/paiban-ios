import Foundation
import SwiftData
import SwiftUI

func canonicalCustomerName(_ rawValue: String) -> String {
    rawValue
        .components(separatedBy: .whitespacesAndNewlines)
        .filter { !$0.isEmpty }
        .joined(separator: " ")
}

func normalizedLookupKey(_ rawValue: String) -> String {
    canonicalCustomerName(rawValue)
        .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
}

func normalizedPhoneDigits(_ rawValue: String) -> String {
    rawValue.filter { $0.isNumber }
}

func matchingCustomer(in customers: [Customer], name: String, phone: String = "", excluding excludedID: UUID? = nil) -> Customer? {
    let normalizedName = normalizedLookupKey(name)
    let normalizedPhone = normalizedPhoneDigits(phone)

    return customers.first { customer in
        if let excludedID, customer.id == excludedID {
            return false
        }
        let samePhone = !normalizedPhone.isEmpty && customer.normalizedPhoneKey == normalizedPhone
        let sameName = !normalizedName.isEmpty && customer.normalizedNameKey == normalizedName
        return samePhone || sameName
    }
}

func hasTimeOverlap(startTime: Date, endTime: Date, otherStartTime: Date, otherEndTime: Date) -> Bool {
    startTime < otherEndTime && otherStartTime < endTime
}

// MARK: - PaymentMethod

enum PaymentMethod: String, CaseIterable, Identifiable {
    case wechat = "微信"
    case alipay = "支付宝"
    case cash = "现金"
    case card = "刷卡"
    case other = "其他"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .wechat: "message.fill"
        case .alipay: "dollarsign.circle.fill"
        case .cash: "banknote.fill"
        case .card: "creditcard.fill"
        case .other: "ellipsis.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .wechat: Color(red: 0.24, green: 0.70, blue: 0.33)
        case .alipay: Color(red: 0.02, green: 0.58, blue: 0.93)
        case .cash: .pbSuccess
        case .card: .pbAccent
        case .other: .pbMuted
        }
    }
}

// MARK: - AppointmentStatus

enum AppointmentStatus: Int, CaseIterable, Identifiable {
    case pending = 0
    case completed = 1
    case cancelled = 2

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .pending: "待服务"
        case .completed: "已完成"
        case .cancelled: "已取消"
        }
    }

    var color: Color {
        switch self {
        case .pending: .pbAccent
        case .completed: .pbSuccess
        case .cancelled: .pbMuted
        }
    }
}

enum CustomerSource: String, CaseIterable, Identifiable {
    case walkIn = "路过进店"
    case wechat = "微信私域"
    case referral = "老带新"
    case reviews = "大众点评"
    case rednote = "小红书"
    case douyin = "抖音"
    case other = "其他"

    var id: String { rawValue }
}

@Model
final class Appointment {
    @Attribute(.unique) var id: UUID
    var customerID: UUID?
    var customerName: String
    var serviceName: String
    var price: Double
    var startTime: Date
    var endTime: Date
    var statusRawValue: Int
    var note: String
    var technicianID: UUID?
    var technicianName: String = ""   // default value ensures lightweight migration
    var paymentMethodRawValue: String = PaymentMethod.wechat.rawValue
    var deposit: Double = 0
    @Relationship(deleteRule: .cascade) var photos: [AppointmentPhoto] = []

    var status: AppointmentStatus {
        get { AppointmentStatus(rawValue: statusRawValue) ?? .pending }
        set { statusRawValue = newValue.rawValue }
    }

    var paymentMethod: PaymentMethod {
        get { PaymentMethod(rawValue: paymentMethodRawValue) ?? .wechat }
        set { paymentMethodRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        customerID: UUID? = nil,
        customerName: String,
        serviceName: String,
        price: Double,
        startTime: Date,
        endTime: Date,
        status: AppointmentStatus = .pending,
        note: String = "",
        technicianID: UUID? = nil,
        technicianName: String = "",
        paymentMethod: PaymentMethod = .wechat,
        deposit: Double = 0
    ) {
        self.id = id
        self.customerID = customerID
        self.customerName = customerName
        self.serviceName = serviceName
        self.price = price
        self.startTime = startTime
        self.endTime = endTime
        self.statusRawValue = status.rawValue
        self.note = note
        self.technicianID = technicianID
        self.technicianName = technicianName
        self.paymentMethodRawValue = paymentMethod.rawValue
        self.deposit = deposit
    }
}

// MARK: - AppointmentPhoto

@Model
final class AppointmentPhoto {
    @Attribute(.unique) var id: UUID
    @Attribute(.externalStorage) var imageData: Data
    var createdAt: Date

    init(id: UUID = UUID(), imageData: Data, createdAt: Date = Date()) {
        self.id = id
        self.imageData = imageData
        self.createdAt = createdAt
    }
}

// MARK: - ServicePackage

@Model
final class ServicePackage {
    @Attribute(.unique) var id: UUID
    var customerID: UUID?
    var customerName: String
    var serviceName: String
    var totalCount: Int
    var usedCount: Int
    var purchasePrice: Double
    var purchaseDate: Date
    var note: String

    var remainingCount: Int { totalCount - usedCount }
    var isActive: Bool { remainingCount > 0 }

    init(
        id: UUID = UUID(),
        customerID: UUID? = nil,
        customerName: String,
        serviceName: String,
        totalCount: Int,
        usedCount: Int = 0,
        purchasePrice: Double,
        purchaseDate: Date = Date(),
        note: String = ""
    ) {
        self.id = id
        self.customerID = customerID
        self.customerName = customerName
        self.serviceName = serviceName
        self.totalCount = totalCount
        self.usedCount = usedCount
        self.purchasePrice = purchasePrice
        self.purchaseDate = purchaseDate
        self.note = note
    }
}

@Model
final class Technician {
    @Attribute(.unique) var id: UUID
    var name: String
    var specialty: String
    var phone: String
    var isActive: Bool
    var sortOrder: Int
    var photoData: Data?

    init(
        id: UUID = UUID(),
        name: String,
        specialty: String = "",
        phone: String = "",
        isActive: Bool = true,
        sortOrder: Int = 0,
        photoData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.specialty = specialty
        self.phone = phone
        self.isActive = isActive
        self.sortOrder = sortOrder
        self.photoData = photoData
    }
}

@Model
final class ServiceItem {
    @Attribute(.unique) var id: UUID
    var name: String
    var category: String
    var defaultPrice: Double
    var defaultDuration: Int

    init(id: UUID = UUID(), name: String, category: String, defaultPrice: Double, defaultDuration: Int) {
        self.id = id
        self.name = name
        self.category = category
        self.defaultPrice = defaultPrice
        self.defaultDuration = defaultDuration
    }
}

@Model
final class Customer {
    @Attribute(.unique) var id: UUID
    var name: String
    var phone: String
    var totalSpent: Double
    var lastVisit: Date
    var tag: String
    var sourceRawValue: String = ""
    var preferenceNote: String = ""   // default value ensures lightweight migration
    var followUpDueDate: Date?
    var lastFollowUpAt: Date?
    var lastFollowUpNote: String = ""
    var photoData: Data?

    var source: CustomerSource? {
        get { CustomerSource(rawValue: sourceRawValue) }
        set { sourceRawValue = newValue?.rawValue ?? "" }
    }

    init(
        id: UUID = UUID(),
        name: String,
        phone: String = "",
        totalSpent: Double = 0,
        lastVisit: Date = Date(),
        tag: String = "",
        source: CustomerSource? = nil,
        preferenceNote: String = "",
        followUpDueDate: Date? = nil,
        lastFollowUpAt: Date? = nil,
        lastFollowUpNote: String = "",
        photoData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.phone = phone
        self.totalSpent = totalSpent
        self.lastVisit = lastVisit
        self.tag = tag
        self.sourceRawValue = source?.rawValue ?? ""
        self.preferenceNote = preferenceNote
        self.followUpDueDate = followUpDueDate
        self.lastFollowUpAt = lastFollowUpAt
        self.lastFollowUpNote = lastFollowUpNote
        self.photoData = photoData
    }
}

extension Customer {
    var normalizedNameKey: String {
        normalizedLookupKey(name)
    }

    var normalizedPhoneKey: String {
        normalizedPhoneDigits(phone)
    }

    var preferenceSummary: String? {
        let trimmed = preferenceNote.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    var followUpSummary: String? {
        let trimmed = lastFollowUpNote.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

// MARK: - ExpenseCategory

enum ExpenseCategory: String, CaseIterable, Identifiable {
    case material = "材料耗品"
    case tool = "工具设备"
    case rent = "房租水电"
    case marketing = "营销推广"
    case salary = "员工薪资"
    case other = "其他支出"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .material: "shippingbox.fill"
        case .tool: "wrench.and.screwdriver.fill"
        case .rent: "house.fill"
        case .marketing: "megaphone.fill"
        case .salary: "person.fill.checkmark"
        case .other: "ellipsis.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .material: Color(red: 0.56, green: 0.76, blue: 0.64)
        case .tool: .pbAccent
        case .rent: Color(red: 0.82, green: 0.60, blue: 0.42)
        case .marketing: Color(red: 0.76, green: 0.54, blue: 0.80)
        case .salary: .pbGold
        case .other: .pbMuted
        }
    }
}

// MARK: - Expense

@Model
final class Expense {
    @Attribute(.unique) var id: UUID
    var date: Date
    var categoryRawValue: String
    var amount: Double
    var note: String

    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        category: ExpenseCategory = .material,
        amount: Double,
        note: String = ""
    ) {
        self.id = id
        self.date = date
        self.categoryRawValue = category.rawValue
        self.amount = amount
        self.note = note
    }
}

@Model
final class AppointmentTemplate {
    @Attribute(.unique) var id: UUID
    var name: String
    var serviceName: String
    var serviceCategory: String
    var price: Double
    var durationMinutes: Int
    var technicianID: UUID?
    var technicianName: String
    var paymentMethodRawValue: String
    var note: String
    var isPinned: Bool
    var createdAt: Date

    var paymentMethod: PaymentMethod {
        get { PaymentMethod(rawValue: paymentMethodRawValue) ?? .wechat }
        set { paymentMethodRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        serviceName: String,
        serviceCategory: String,
        price: Double,
        durationMinutes: Int,
        technicianID: UUID? = nil,
        technicianName: String = "",
        paymentMethod: PaymentMethod = .wechat,
        note: String = "",
        isPinned: Bool = true,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.serviceName = serviceName
        self.serviceCategory = serviceCategory
        self.price = price
        self.durationMinutes = durationMinutes
        self.technicianID = technicianID
        self.technicianName = technicianName
        self.paymentMethodRawValue = paymentMethod.rawValue
        self.note = note
        self.isPinned = isPinned
        self.createdAt = createdAt
    }
}
