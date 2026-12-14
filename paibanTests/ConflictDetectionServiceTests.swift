import XCTest
@testable import paiban

final class ConflictDetectionServiceTests: XCTestCase {
    
    func testHasTimeOverlap() {
        // 测试时间重叠检测
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // 创建时间段
        let start1 = calendar.date(byAdding: .hour, value: 9, to: today)!
        let end1 = calendar.date(byAdding: .hour, value: 10, to: today)!
        
        let start2 = calendar.date(byAdding: .hour, value: 9, to: today)!
        let end2 = calendar.date(byAdding: .hour, value: 10, to: today)!
        
        let start3 = calendar.date(byAdding: .hour, value: 10, to: today)!
        let end3 = calendar.date(byAdding: .hour, value: 11, to: today)!
        
        let start4 = calendar.date(byAdding: .hour, value: 8, to: today)!
        let end4 = calendar.date(byAdding: .hour, value: 9, to: today)!
        
        // 测试完全重叠
        XCTAssertTrue(ConflictDetectionService.hasTimeOverlap(
            startTime: start1, endTime: end1,
            otherStartTime: start2, otherEndTime: end2
        ))
        
        // 测试部分重叠
        XCTAssertTrue(ConflictDetectionService.hasTimeOverlap(
            startTime: start1, endTime: end1,
            otherStartTime: calendar.date(byAdding: .minute, value: 30, to: start1)!,
            otherEndTime: calendar.date(byAdding: .minute, value: 30, to: end1)!
        ))
        
        // 测试不重叠（相邻）
        XCTAssertFalse(ConflictDetectionService.hasTimeOverlap(
            startTime: start1, endTime: end1,
            otherStartTime: start3, otherEndTime: end3
        ))
        
        // 测试不重叠（间隔）
        XCTAssertFalse(ConflictDetectionService.hasTimeOverlap(
            startTime: start1, endTime: end1,
            otherStartTime: start4, otherEndTime: end4
        ))
    }
    
    func testFindConflictingAppointment() {
        // 测试查找冲突预约
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // 创建测试预约
        let appointment1 = Appointment(
            customerName: "客户A",
            serviceName: "服务A",
            price: 100,
            startTime: calendar.date(byAdding: .hour, value: 9, to: today)!,
            endTime: calendar.date(byAdding: .hour, value: 10, to: today)!,
            technicianName: "技师A"
        )
        
        let appointment2 = Appointment(
            customerName: "客户B",
            serviceName: "服务B",
            price: 200,
            startTime: calendar.date(byAdding: .hour, value: 9, to: today)!,
            endTime: calendar.date(byAdding: .hour, value: 10, to: today)!,
            technicianName: "技师A"
        )
        
        let appointment3 = Appointment(
            customerName: "客户C",
            serviceName: "服务C",
            price: 150,
            startTime: calendar.date(byAdding: .hour, value: 10, to: today)!,
            endTime: calendar.date(byAdding: .hour, value: 11, to: today)!,
            technicianName: "技师B"
        )
        
        let appointments = [appointment1, appointment2, appointment3]
        
        // 测试同一技师冲突
        let conflict1 = ConflictDetectionService.findConflictingAppointment(
            for: appointment1,
            in: appointments,
            proposedStart: calendar.date(byAdding: .hour, value: 9, to: today)!,
            proposedEnd: calendar.date(byAdding: .hour, value: 10, to: today)!
        )
        XCTAssertNotNil(conflict1)
        XCTAssertEqual(conflict1?.id, appointment2.id)
        
        // 测试无冲突
        let noConflict = ConflictDetectionService.findConflictingAppointment(
            for: appointment1,
            in: appointments,
            proposedStart: calendar.date(byAdding: .hour, value: 11, to: today)!,
            proposedEnd: calendar.date(byAdding: .hour, value: 12, to: today)!
        )
        XCTAssertNil(noConflict)
    }
    
    func testBuildConflictMessage() {
        // 测试构建冲突消息
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        let appointment = Appointment(
            customerName: "客户A",
            serviceName: "服务A",
            price: 100,
            startTime: calendar.date(byAdding: .hour, value: 9, to: today)!,
            endTime: calendar.date(byAdding: .hour, value: 10, to: today)!,
            technicianName: "技师A"
        )
        
        let conflicting = Appointment(
            customerName: "客户B",
            serviceName: "服务B",
            price: 200,
            startTime: calendar.date(byAdding: .hour, value: 9, to: today)!,
            endTime: calendar.date(byAdding: .hour, value: 10, to: today)!,
            technicianName: "技师A"
        )
        
        let message = ConflictDetectionService.buildConflictMessage(
            for: appointment,
            conflicting: conflicting
        )
        
        XCTAssertTrue(message.contains("同一技师"))
        XCTAssertTrue(message.contains("服务B"))
    }
}