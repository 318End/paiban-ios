import Foundation

class ConflictDetectionService {
    
    /// 检查两个时间段是否有重叠
    static func hasTimeOverlap(startTime: Date, endTime: Date, otherStartTime: Date, otherEndTime: Date) -> Bool {
        startTime < otherEndTime && otherStartTime < endTime
    }
    
    /// 查找与给定预约冲突的预约
    static func findConflictingAppointment(
        for appointment: Appointment,
        in appointments: [Appointment],
        proposedStart: Date,
        proposedEnd: Date
    ) -> Appointment? {
        return appointments.first { other in
            guard other.id != appointment.id else { return false }
            guard other.status != .cancelled else { return false }
            
            // 检查时间重叠
            guard hasTimeOverlap(
                startTime: proposedStart,
                endTime: proposedEnd,
                otherStartTime: other.startTime,
                otherEndTime: other.endTime
            ) else {
                return false
            }
            
            // 检查是否同一技师或同一客户
            let sameTechnician = isSameTechnician(appointment, other)
            let sameCustomer = isSameCustomer(appointment, other)
            
            return sameTechnician || sameCustomer
        }
    }
    
    /// 检查两个预约是否是同一技师
    static func isSameTechnician(_ appointment1: Appointment, _ appointment2: Appointment) -> Bool {
        let id1 = appointment1.technicianID
        let id2 = appointment2.technicianID
        let name1 = appointment1.technicianName
        let name2 = appointment2.technicianName

        if let id1, let id2 {
            return id1 == id2
        }
        if let id1 {
            return id1.uuidString == name2 || (!name1.isEmpty && name1 == name2)
        }
        if let id2 {
            return name1 == id2.uuidString || (!name2.isEmpty && name1 == name2)
        }
        return !name1.isEmpty && name1 == name2
    }
    
    /// 检查两个预约是否是同一客户
    static func isSameCustomer(_ appointment1: Appointment, _ appointment2: Appointment) -> Bool {
        if let custID1 = appointment1.customerID, let custID2 = appointment2.customerID {
            return custID1 == custID2
        }
        
        return normalizedLookupKey(appointment1.customerName) == normalizedLookupKey(appointment2.customerName)
    }
    
    /// 构建冲突消息
    static func buildConflictMessage(
        for appointment: Appointment,
        conflicting: Appointment,
        proposedStart: Date? = nil,
        proposedEnd: Date? = nil
    ) -> String {
        var reasons: [String] = []
        
        if isSameTechnician(appointment, conflicting) {
            reasons.append("同一技师")
        }
        
        if isSameCustomer(appointment, conflicting) {
            reasons.append("同一客户")
        }
        
        let reasonText = reasons.isEmpty ? "" : "（\(reasons.joined(separator: "、"))）"
        let timeRange = conflicting.startTime.formattedTimeRange(to: conflicting.endTime)
        
        return "与 \(conflicting.customerName) 的 \(conflicting.serviceName) 时间冲突\(reasonText)\n预约时间：\(timeRange)"
    }
    
    /// 检查时间是否在营业时间内
    static func fitsWorkingHours(start: Date, end: Date, day: Date, startHour: Int, endHour: Int) -> Bool {
        let calendar = Calendar.current
        guard let dayStart = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: day),
              let dayEnd = calendar.date(bySettingHour: endHour, minute: 0, second: 0, of: day) else {
            return false
        }
        return start >= dayStart && end <= dayEnd
    }
    
    /// 查找与给定客户名和技师名冲突的预约（用于QuickAddSheet等场景）
    static func findConflictingAppointment(
        customerName: String,
        technicianName: String,
        startTime: Date,
        endTime: Date,
        in appointments: [Appointment]
    ) -> Appointment? {
        let normalizedCustomerName = normalizedLookupKey(customerName)
        
        return appointments.first { appointment in
            guard appointment.status != .cancelled else { return false }
            
            // 检查时间重叠
            guard hasTimeOverlap(
                startTime: startTime,
                endTime: endTime,
                otherStartTime: appointment.startTime,
                otherEndTime: appointment.endTime
            ) else {
                return false
            }
            
            // 检查是否同一技师或同一客户
            let sameTechnician = !technicianName.isEmpty && appointment.technicianName == technicianName
            let sameCustomer = !normalizedCustomerName.isEmpty && normalizedLookupKey(appointment.customerName) == normalizedCustomerName
            
            return sameTechnician || sameCustomer
        }
    }
    
    /// 构建冲突消息（用于QuickAddSheet等场景）
    static func buildConflictMessage(
        for appointment: Appointment,
        customerName: String,
        technicianName: String
    ) -> String {
        let sameTechnician = !technicianName.isEmpty && appointment.technicianName == technicianName
        let sameCustomer = !customerName.isEmpty && normalizedLookupKey(appointment.customerName) == normalizedLookupKey(customerName)
        let timeRange = appointment.startTime.formattedTimeRange(to: appointment.endTime)
        
        if sameTechnician && sameCustomer {
            return "\(appointment.customerName) 已在 \(timeRange) 安排给 \(appointment.technicianName) 进行 \(appointment.serviceName)，请换时间或更换人员。"
        }
        if sameTechnician {
            return "\(appointment.technicianName) 在 \(timeRange) 已有 \(appointment.serviceName) 预约，请换个时间段。"
        }
        return "客户“\(appointment.customerName)”在 \(timeRange) 已有其他预约，建议确认后再记单。"
    }
}