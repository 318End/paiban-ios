import Foundation
import StoreKit

@Observable
class StoreManager {
    static let shared = StoreManager()
    
    private let productID = "org.example.paiban.demo.pro.lifetime"
    private let proEntitlementKey = "isProUser"
    
    var products: [Product] = []
    var isProUser: Bool {
        UserDefaults.standard.bool(forKey: proEntitlementKey)
    }
    
    init() {
        Task {
            await loadProducts()
            await updateEntitlements()
        }
    }
    
    @MainActor
    func loadProducts() async {
        do {
            products = try await Product.products(for: [productID])
        } catch {
            print("Failed to load products: \(error)")
        }
    }
    
    @MainActor
    func purchase(_ product: Product) async throws -> Bool {
        let result = try await product.purchase()
        
        switch result {
        case .success(let verification):
            switch verification {
            case .verified(let transaction):
                // 验证成功，更新用户状态
                await updateEntitlements()
                await transaction.finish()
                return true
            case .unverified(_, let error):
                print("Transaction unverified: \(error)")
                return false
            }
        case .userCancelled:
            return false
        case .pending:
            return false
        @unknown default:
            return false
        }
    }
    
    @MainActor
    func updateEntitlements() async {
        // 检查所有交易记录
        var isPro = false
        
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                if transaction.productID == productID {
                    isPro = true
                }
            case .unverified(_, _):
                continue
            }
        }
        
        UserDefaults.standard.set(isPro, forKey: proEntitlementKey)
    }
    
    func restorePurchases() async throws {
        try await AppStore.sync()
        await updateEntitlements()
    }
    
    // 免费版限制检查
    func canCreateAppointment() -> Bool {
        if isProUser {
            return true
        }
        
        // 免费版限制：每月50个订单
        let currentMonth = Calendar.current.component(.month, from: Date())
        let currentYear = Calendar.current.component(.year, from: Date())
        
        let monthKey = "appointmentCount_\(currentYear)_\(currentMonth)"
        let currentCount = UserDefaults.standard.integer(forKey: monthKey)
        
        return currentCount < 50
    }
    
    func incrementAppointmentCount() {
        if !isProUser {
            let currentMonth = Calendar.current.component(.month, from: Date())
            let currentYear = Calendar.current.component(.year, from: Date())
            
            let monthKey = "appointmentCount_\(currentYear)_\(currentMonth)"
            let currentCount = UserDefaults.standard.integer(forKey: monthKey)
            UserDefaults.standard.set(currentCount + 1, forKey: monthKey)
        }
    }
    
    func canViewOldData() -> Bool {
        if isProUser {
            return true
        }
        
        // 免费版限制：只能查看近7天数据
        return true // 这里在视图层面进行限制
    }
}