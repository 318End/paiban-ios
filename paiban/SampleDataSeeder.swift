import Foundation
import SwiftData

enum SampleDataSeeder {
    static func seedIfNeeded(context: ModelContext) {
#if DEBUG
        // seed only when table is empty
        let existing = try? context.fetch(FetchDescriptor<ServiceItem>())
        guard existing?.isEmpty == true else { return }

        let services = [
            ServiceItem(name: "经典单色美甲", category: "美甲", defaultPrice: 128, defaultDuration: 60),
            ServiceItem(name: "法式渐变美甲", category: "美甲", defaultPrice: 198, defaultDuration: 90),
            ServiceItem(name: "猫眼光疗甲", category: "美甲", defaultPrice: 238, defaultDuration: 90),
            ServiceItem(name: "深层面部护理", category: "护理", defaultPrice: 468, defaultDuration: 90),
            ServiceItem(name: "肩颈舒缓理疗", category: "护理", defaultPrice: 268, defaultDuration: 60),
            ServiceItem(name: "精油全身 SPA", category: "护理", defaultPrice: 688, defaultDuration: 120),
            ServiceItem(name: "自然款美睫", category: "美睫", defaultPrice: 238, defaultDuration: 80),
            ServiceItem(name: "嫁接日系单簇", category: "美睫", defaultPrice: 318, defaultDuration: 90),
            ServiceItem(name: "眉形设计修整", category: "纹绣", defaultPrice: 188, defaultDuration: 45)
        ]

        let technicians = [
            Technician(name: "示例技师 1", specialty: "美甲 · 美睫", phone: "2025550101", isActive: true, sortOrder: 0),
            Technician(name: "示例技师 2", specialty: "护理 · SPA",   phone: "2025550102", isActive: true, sortOrder: 1),
            Technician(name: "示例技师 3", specialty: "纹绣 · 眉型",   phone: "2025550103", isActive: true, sortOrder: 2)
        ]

        let customers = [
            Customer(name: "示例顾客 1", phone: "2025550104", totalSpent: 0, lastVisit: .distantPast, tag: "VIP", source: .rednote, preferenceNote: "演示备注"),
            Customer(name: "示例顾客 2", phone: "2025550105", totalSpent: 0, lastVisit: .distantPast, tag: "VIP", source: .wechat, preferenceNote: "演示备注"),
            Customer(name: "示例顾客 3",   phone: "2025550106", totalSpent: 0, lastVisit: .distantPast, tag: "", source: .referral, preferenceNote: "演示备注"),
            Customer(name: "示例顾客 4", phone: "2025550107", totalSpent: 0, lastVisit: .distantPast, tag: "新客", source: .reviews, preferenceNote: "演示备注"),
            Customer(name: "示例顾客 5",   phone: "2025550108", totalSpent: 0, lastVisit: .distantPast, tag: "", source: .walkIn, preferenceNote: "演示备注"),
            Customer(name: "示例顾客 6", phone: "2025550109", totalSpent: 0, lastVisit: .distantPast, tag: "VIP", source: .wechat, preferenceNote: "演示备注"),
            Customer(name: "示例顾客 7", phone: "2025550110", totalSpent: 0, lastVisit: .distantPast, tag: "", source: .douyin, preferenceNote: "演示备注")
        ]
        let customerByName = Dictionary(uniqueKeysWithValues: customers.map { ($0.name, $0) })
        let technicianByName = Dictionary(uniqueKeysWithValues: technicians.map { ($0.name, $0) })

        // today
        let appointments: [Appointment] = [
            // Today - pending
            Appointment(customerID: customerByName["示例顾客 6"]?.id, customerName: "示例顾客 6", serviceName: "深层面部护理", price: 468,
                        startTime: today(9, 30), endTime: today(11, 0),
                        status: .pending, note: "演示备注", technicianID: technicianByName["示例技师 2"]?.id, technicianName: "示例技师 2"),
            Appointment(customerID: customerByName["示例顾客 1"]?.id, customerName: "示例顾客 1", serviceName: "猫眼光疗甲", price: 238,
                        startTime: today(13, 0), endTime: today(14, 30),
                        status: .pending, note: "演示备注", technicianID: technicianByName["示例技师 1"]?.id, technicianName: "示例技师 1"),
            Appointment(customerID: customerByName["示例顾客 7"]?.id, customerName: "示例顾客 7", serviceName: "肩颈舒缓理疗", price: 268,
                        startTime: today(15, 0), endTime: today(16, 0),
                        status: .pending, note: "", technicianID: technicianByName["示例技师 2"]?.id, technicianName: "示例技师 2"),
            // Today - done
            Appointment(customerID: customerByName["示例顾客 4"]?.id, customerName: "示例顾客 4", serviceName: "眉形设计修整", price: 188,
                        startTime: today(10, 0), endTime: today(10, 45),
                        status: .completed, note: "演示备注", technicianName: "示例技师 3"),

            // Yesterday
            Appointment(customerID: customerByName["示例顾客 2"]?.id, customerName: "示例顾客 2", serviceName: "自然款美睫", price: 238,
                        startTime: daysAgo(1, 10, 0), endTime: daysAgo(1, 11, 20),
                        status: .completed, note: "", technicianName: "示例技师 1"),
            Appointment(customerID: customerByName["示例顾客 6"]?.id, customerName: "示例顾客 6", serviceName: "肩颈舒缓理疗", price: 268,
                        startTime: daysAgo(1, 14, 0), endTime: daysAgo(1, 15, 0),
                        status: .completed, note: "", technicianName: "示例技师 2"),

            // 3 days ago
            Appointment(customerID: customerByName["示例顾客 1"]?.id, customerName: "示例顾客 1", serviceName: "法式渐变美甲", price: 198,
                        startTime: daysAgo(3, 14, 0), endTime: daysAgo(3, 15, 30),
                        status: .completed, note: "演示备注", technicianName: "示例技师 1"),

            // 5 days ago
            Appointment(customerID: customerByName["示例顾客 3"]?.id, customerName: "示例顾客 3", serviceName: "经典单色美甲", price: 128,
                        startTime: daysAgo(5, 16, 0), endTime: daysAgo(5, 17, 0),
                        status: .completed, note: "", technicianName: "示例技师 1"),

            // 6 days ago
            Appointment(customerID: customerByName["示例顾客 2"]?.id, customerName: "示例顾客 2", serviceName: "深层面部护理", price: 468,
                        startTime: daysAgo(6, 10, 0), endTime: daysAgo(6, 11, 30),
                        status: .completed, note: "", technicianName: "示例技师 2"),

            // 8 days ago - cancelled
            Appointment(customerID: customerByName["示例顾客 5"]?.id, customerName: "示例顾客 5", serviceName: "精油全身 SPA", price: 688,
                        startTime: daysAgo(8, 11, 0), endTime: daysAgo(8, 13, 0),
                        status: .cancelled, note: "演示备注", technicianName: "示例技师 2"),

            // 10 days ago
            Appointment(customerID: customerByName["示例顾客 7"]?.id, customerName: "示例顾客 7", serviceName: "肩颈舒缓理疗", price: 268,
                        startTime: daysAgo(10, 15, 0), endTime: daysAgo(10, 16, 0),
                        status: .completed, note: "", technicianName: "示例技师 2"),

            // 14 days ago
            Appointment(customerID: customerByName["示例顾客 2"]?.id, customerName: "示例顾客 2", serviceName: "嫁接日系单簇", price: 318,
                        startTime: daysAgo(14, 10, 0), endTime: daysAgo(14, 11, 30),
                        status: .completed, note: "", technicianName: "示例技师 1"),

            // Last month
            Appointment(customerID: customerByName["示例顾客 1"]?.id, customerName: "示例顾客 1", serviceName: "精油全身 SPA", price: 688,
                        startTime: daysAgo(35, 14, 0), endTime: daysAgo(35, 16, 0),
                        status: .completed, note: "", technicianName: "示例技师 2"),
            Appointment(customerID: customerByName["示例顾客 2"]?.id, customerName: "示例顾客 2", serviceName: "猫眼光疗甲", price: 238,
                        startTime: daysAgo(40, 10, 0), endTime: daysAgo(40, 11, 30),
                        status: .completed, note: "", technicianName: "示例技师 1"),
            Appointment(customerID: customerByName["示例顾客 6"]?.id, customerName: "示例顾客 6", serviceName: "深层面部护理", price: 468,
                        startTime: daysAgo(45, 9, 30), endTime: daysAgo(45, 11, 0),
                        status: .completed, note: "", technicianName: "示例技师 2"),

            // Future - tomorrow
            Appointment(customerID: customerByName["示例顾客 2"]?.id, customerName: "示例顾客 2", serviceName: "经典单色美甲", price: 128,
                        startTime: daysAhead(1, 14, 0), endTime: daysAhead(1, 15, 0),
                        status: .pending, note: "演示备注", technicianName: "示例技师 1"),

            // Future - day after tomorrow
            Appointment(customerID: customerByName["示例顾客 1"]?.id, customerName: "示例顾客 1", serviceName: "精油全身 SPA", price: 688,
                        startTime: daysAhead(2, 10, 0), endTime: daysAhead(2, 12, 0),
                        status: .pending, note: "", technicianName: "示例技师 2")
        ]

        services.forEach(context.insert)
        technicians.forEach(context.insert)
        customers.forEach(context.insert)
        appointments.forEach(context.insert)
        customers.forEach { syncCustomerSummary($0, appointments: appointments) }
        try? context.save()
#endif
    }

    // MARK: - Date helpers

    private static let cal = Calendar.current

    private static func today(_ h: Int, _ m: Int) -> Date {
        cal.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }

    private static func daysAgo(_ d: Int, _ h: Int = 10, _ m: Int = 0) -> Date {
        let base = cal.date(byAdding: .day, value: -d, to: Date()) ?? Date()
        return cal.date(bySettingHour: h, minute: m, second: 0, of: base) ?? base
    }

    private static func daysAhead(_ d: Int, _ h: Int = 10, _ m: Int = 0) -> Date {
        let base = cal.date(byAdding: .day, value: d, to: Date()) ?? Date()
        return cal.date(bySettingHour: h, minute: m, second: 0, of: base) ?? base
    }
}
