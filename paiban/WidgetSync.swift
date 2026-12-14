import Foundation
import WidgetKit

enum WidgetSync {
    static func syncTodaySchedule(appointments: [Appointment]) {
        let sharedDefaults = UserDefaults(suiteName: "group.org.example.paiban")
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        let todayItems: [ScheduleItem] = appointments
            .filter { calendar.isDate($0.startTime, inSameDayAs: today) && $0.status != .cancelled }
            .sorted { $0.startTime < $1.startTime }
            .prefix(8)
            .map { appt in
                let formatter = DateFormatter()
                formatter.dateFormat = "HH:mm"
                return ScheduleItem(
                    name: appt.customerName,
                    service: appt.serviceName,
                    time: formatter.string(from: appt.startTime)
                )
            }

        if let data = try? JSONEncoder().encode(todayItems) {
            sharedDefaults?.set(data, forKey: "todaySchedule")
        }

        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct ScheduleItem: Codable, Identifiable {
    var id: String { name + time }
    let name: String
    let service: String
    let time: String
}