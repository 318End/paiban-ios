import XCTest
@testable import paiban

final class CustomerMatchingTests: XCTestCase {
    
    func testCanonicalCustomerName() {
        // 测试客户名称规范化
        XCTAssertEqual(canonicalCustomerName("张三"), "张三")
        XCTAssertEqual(canonicalCustomerName(" 张三 "), "张三")
        XCTAssertEqual(canonicalCustomerName("  张  三  "), "张 三")
        XCTAssertEqual(canonicalCustomerName(""), "")
    }
    
    func testNormalizedLookupKey() {
        // 测试查找键规范化
        XCTAssertEqual(normalizedLookupKey("张三"), normalizedLookupKey("张三"))
        XCTAssertEqual(normalizedLookupKey("张三"), normalizedLookupKey("张 三"))
        XCTAssertEqual(normalizedLookupKey("张三"), normalizedLookupKey("张三 "))
        XCTAssertNotEqual(normalizedLookupKey("张三"), normalizedLookupKey("李四"))
    }
    
    func testMatchingCustomer() {
        // 测试客户匹配
        let customer1 = Customer(name: "张三", phone: "2025550150")
        let customer2 = Customer(name: "李四", phone: "2025550151")
        let customer3 = Customer(name: "张 三", phone: "2025550152")
        
        let customers = [customer1, customer2, customer3]
        
        // 精确匹配
        let match1 = matchingCustomer(in: customers, name: "张三", phone: "2025550150")
        XCTAssertNotNil(match1)
        XCTAssertEqual(match1?.id, customer1.id)
        
        // 名称匹配（忽略空格）
        let match2 = matchingCustomer(in: customers, name: "张 三", phone: "2025550152")
        XCTAssertNotNil(match2)
        XCTAssertEqual(match2?.id, customer3.id)
        
        // 电话匹配
        let match3 = matchingCustomer(in: customers, name: "王五", phone: "2025550151")
        XCTAssertNotNil(match3)
        XCTAssertEqual(match3?.id, customer2.id)
        
        // 无匹配
        let noMatch = matchingCustomer(in: customers, name: "王五", phone: "2025550153")
        XCTAssertNil(noMatch)
        
        // 排除特定客户
        let match4 = matchingCustomer(in: customers, name: "张三", phone: "2025550150", excluding: customer1.id)
        XCTAssertNil(match4)
    }
}