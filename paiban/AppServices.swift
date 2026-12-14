import Foundation
import SwiftData
import UserNotifications

struct CustomerMetrics {
    let totalSpent: Double
    let visitCount: Int
    let lastVisit: Date?
}

struct ReceivableItem: Identifiable {
    let appointment: Appointment
    let outstandingAmount: Double

    var id: UUID { appointment.id }
}

func appointmentBelongs(_ appointment: Appointment, to customer: Customer) -> Bool {
    if let customerID = appointment.customerID {
        return customerID == customer.id
    }
    return normalizedLookupKey(appointment.customerName) == customer.normalizedNameKey
}

func packageBelongs(_ package: ServicePackage, to customer: Customer) -> Bool {
    if let customerID = package.customerID {
        return customerID == customer.id
    }
    return normalizedLookupKey(package.customerName) == customer.normalizedNameKey
}

func customer(for appointment: Appointment, in customers: [Customer]) -> Customer? {
    if let customerID = appointment.customerID {
        return customers.first { $0.id == customerID }
    }
    return customers.first { normalizedLookupKey(appointment.customerName) == $0.normalizedNameKey }
}

func technician(for appointment: Appointment, in technicians: [Technician]) -> Technician? {
    if let technicianID = appointment.technicianID {
        return technicians.first { $0.id == technicianID }
    }
    guard !appointment.technicianName.isEmpty else { return nil }
    return technicians.first { $0.name == appointment.technicianName }
}

func customerMetrics(for customer: Customer, appointments: [Appointment]) -> CustomerMetrics {
    let relevantAppointments = appointments
        .filter { appointmentBelongs($0, to: customer) && $0.status != .cancelled }

    let completedRevenue = relevantAppointments
        .filter { $0.status == .completed }
        .reduce(0) { $0 + $1.price }

    return CustomerMetrics(
        totalSpent: completedRevenue,
        visitCount: relevantAppointments.count,
        lastVisit: relevantAppointments.map(\.startTime).max()
    )
}

@discardableResult
func syncCustomerSummary(_ customer: Customer, appointments: [Appointment]) -> CustomerMetrics {
    let metrics = customerMetrics(for: customer, appointments: appointments)
    customer.totalSpent = metrics.totalSpent
    customer.lastVisit = metrics.lastVisit ?? .distantPast
    return metrics
}

enum CustomerSummaryStore {
    static func syncAll(in context: ModelContext) {
        let customers = (try? context.fetch(FetchDescriptor<Customer>())) ?? []
        let appointments = (try? context.fetch(FetchDescriptor<Appointment>())) ?? []

        for customer in customers {
            syncCustomerSummary(customer, appointments: appointments)
        }

        try? context.save()
    }
}

@discardableResult
func syncAppointmentTechnician(_ appointment: Appointment, technicians: [Technician]) -> Technician? {
    if let matchedTechnician = technician(for: appointment, in: technicians) {
        appointment.technicianID = matchedTechnician.id
        appointment.technicianName = matchedTechnician.name
        return matchedTechnician
    }
    if appointment.technicianName.isEmpty {
        appointment.technicianID = nil
    }
    return nil
}

func firstActivePackage(for appointment: Appointment, packages: [ServicePackage]) -> ServicePackage? {
    guard let customerID = appointment.customerID else { return nil }
    return packages
        .filter {
            $0.customerID == customerID &&
            $0.serviceName == appointment.serviceName &&
            $0.remainingCount > 0
        }
        .sorted { lhs, rhs in
            if lhs.purchaseDate == rhs.purchaseDate {
                return lhs.remainingCount < rhs.remainingCount
            }
            return lhs.purchaseDate < rhs.purchaseDate
        }
        .first
}

@discardableResult
func consumePackageIfPossible(for appointment: Appointment, packages: [ServicePackage]) -> ServicePackage? {
    guard let package = firstActivePackage(for: appointment, packages: packages) else { return nil }
    guard package.usedCount < package.totalCount else { return nil }
    package.usedCount += 1
    return package
}

func receivableItems(from appointments: [Appointment]) -> [ReceivableItem] {
    appointments
        .filter { $0.status != .cancelled }
        .compactMap { appointment in
            let outstanding = max(appointment.price - appointment.deposit, 0)
            guard outstanding > 0 else { return nil }
            return ReceivableItem(appointment: appointment, outstandingAmount: outstanding)
        }
        .sorted { lhs, rhs in
            if lhs.appointment.startTime == rhs.appointment.startTime {
                return lhs.appointment.customerName < rhs.appointment.customerName
            }
            return lhs.appointment.startTime < rhs.appointment.startTime
        }
}

func nextFollowUpDueDate(from lastVisit: Date?) -> Date? {
    guard let lastVisit else { return nil }
    return Calendar.current.date(byAdding: .day, value: 30, to: lastVisit)
}

enum AppointmentReminderScheduler {
    static func sync(
        appointments: [Appointment],
        enabled: Bool,
        reminderMinutes: Int
    ) {
        Task {
            let center = UNUserNotificationCenter.current()
            let identifiers = appointments.map { identifier(for: $0.id) }
            center.removePendingNotificationRequests(withIdentifiers: identifiers)

            guard enabled else { return }

            let settings = await center.notificationSettings()
            let authorizedStates: Set<UNAuthorizationStatus> = [.authorized, .provisional, .ephemeral]
            guard authorizedStates.contains(settings.authorizationStatus) else { return }

            for appointment in appointments where appointment.status == .pending {
                let triggerDate = appointment.startTime.addingTimeInterval(TimeInterval(-reminderMinutes * 60))
                guard triggerDate > Date() else { continue }

                let content = UNMutableNotificationContent()
                content.title = "\(appointment.customerName) 即将到店"
                content.body = "\(appointment.startTime.formattedTimeRange(to: appointment.endTime)) · \(appointment.serviceName)"
                content.sound = .default

                let components = Calendar.current.dateComponents(
                    [.year, .month, .day, .hour, .minute],
                    from: triggerDate
                )
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(
                    identifier: identifier(for: appointment.id),
                    content: content,
                    trigger: trigger
                )

                try? await center.add(request)
            }
        }
    }

    static func removeAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    private static func identifier(for id: UUID) -> String {
        "appointment-reminder-\(id.uuidString)"
    }
}
