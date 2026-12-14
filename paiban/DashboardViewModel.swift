import Foundation
import SwiftData
import SwiftUI

@Observable
class DashboardViewModel {
    private var modelContext: ModelContext
    
    var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    var selectedAppointments: [Appointment] = []
    var selectedIncome: Double = 0
    var hasPending: Bool = false
    var appointmentDays: Set<String> = []
    
    private let calendar = Calendar.current
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    func loadAppointments(from appointments: [Appointment]) {
        selectedAppointments = appointments
            .filter { calendar.isDate($0.startTime, inSameDayAs: selectedDate) }
            .sorted { $0.startTime < $1.startTime }
        
        selectedIncome = selectedAppointments
            .filter { $0.status != .cancelled }
            .reduce(0) { $0 + $1.price }
        
        hasPending = selectedAppointments.contains { $0.status == .pending }
        
        appointmentDays = Set(appointments.filter { $0.status != .cancelled }.map { appt in
            let c = calendar.dateComponents([.year, .month, .day], from: appt.startTime)
            return "\(c.year!)-\(c.month!)-\(c.day!)"
        })
    }
    
    func moveAppointment(_ appointment: Appointment, to newStartTime: Date) {
        let duration = appointment.endTime.timeIntervalSince(appointment.startTime)
        let newEndTime = newStartTime.addingTimeInterval(duration)
        
        // Validate time range
        guard let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: selectedDate)),
              newStartTime >= calendar.startOfDay(for: selectedDate),
              newEndTime <= nextDay else {
            return
        }
        
        // Check for conflicts
        if let conflict = findConflictingAppointment(for: appointment, startTime: newStartTime, endTime: newEndTime) {
            // Handle conflict - could show alert or prevent move
            return
        }
        
        // Update appointment
        appointment.startTime = newStartTime
        appointment.endTime = newEndTime
        
        do {
            try modelContext.save()
        } catch {
            // Handle error
            print("Failed to save appointment: \(error)")
        }
    }
    
    func findConflictingAppointment(for appointment: Appointment, startTime: Date, endTime: Date) -> Appointment? {
        return selectedAppointments.first { other in
            guard other.id != appointment.id else { return false }
            guard other.status != .cancelled else { return false }
            
            // Check time overlap
            let hasOverlap = startTime < other.endTime && other.startTime < endTime
            guard hasOverlap else { return false }
            
            // Check same technician or same customer
            let sameTechnician = appointment.technicianID != nil && appointment.technicianID == other.technicianID
            let sameCustomer = appointment.customerID != nil && appointment.customerID == other.customerID
            
            return sameTechnician || sameCustomer
        }
    }
    
    func buildConflictMessage(for appointment: Appointment, conflicting: Appointment) -> String {
        var reasons: [String] = []
        
        if let techID = appointment.technicianID, techID == conflicting.technicianID {
            reasons.append("同一技师")
        }
        
        if let custID = appointment.customerID, custID == conflicting.customerID {
            reasons.append("同一客户")
        }
        
        let reasonText = reasons.isEmpty ? "" : "（\(reasons.joined(separator: "、"))）"
        return "与 \(conflicting.customerName) 的 \(conflicting.serviceName) 时间冲突\(reasonText)"
    }
    
    var dayLabel: String {
        if calendar.isDateInToday(selectedDate) { return "今日日程" }
        if calendar.isDateInTomorrow(selectedDate) { return "明日预约" }
        if calendar.isDateInYesterday(selectedDate) { return "昨日记录" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEEE"
        return f.string(from: selectedDate)
    }
    
    var timelineStartHour: Int {
        let workStartHour = UserDefaults.standard.integer(forKey: "workStartHour")
        let workEndHour = UserDefaults.standard.integer(forKey: "workEndHour")
        return min(workStartHour, max(workEndHour - 1, workStartHour))
    }
    
    var timelineEndHour: Int {
        let workStartHour = UserDefaults.standard.integer(forKey: "workStartHour")
        let workEndHour = UserDefaults.standard.integer(forKey: "workEndHour")
        return max(workEndHour, timelineStartHour + 1)
    }
}