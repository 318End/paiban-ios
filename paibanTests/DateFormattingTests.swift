import XCTest
@testable import paiban

final class DateFormattingTests: XCTestCase {
    
    func testFormattedTimeRange() {
        // 测试时间范围格式化
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        let startTime = calendar.date(byAdding: .hour, value: 9, to: today)!
        let endTime = calendar.date(byAdding: .hour, value: 10, to: today)!
        
        let timeRange = startTime.formattedTimeRange(to: endTime)
        
        // 验证格式为 "HH:mm - HH:mm"
        let components = timeRange.components(separatedBy: " - ")
        XCTAssertEqual(components.count, 2)
        XCTAssertEqual(components[0], "09:00")
        XCTAssertEqual(components[1], "10:00")
    }
    
    func testShortMonthDayText() {
        // 测试短日期格式
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        let date = calendar.date(byAdding: .day, value: 1, to: today)!
        let shortText = date.shortMonthDayText
        
        // 验证格式为 "M月d日"
        XCTAssertTrue(shortText.contains("月"))
        XCTAssertTrue(shortText.contains("日"))
    }
    
    func testYuanText() {
        // 测试人民币格式化
        let amount1 = 100.0
        let amount2 = 100.50
        let amount3 = 0.0
        
        XCTAssertEqual(amount1.yuanText, "¥100")
        XCTAssertEqual(amount2.yuanText, "¥100.50")
        XCTAssertEqual(amount3.yuanText, "¥0")
    }
}