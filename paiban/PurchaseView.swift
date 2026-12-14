import SwiftUI
import StoreKit

struct PurchaseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(StoreManager.self) private var storeManager
    
    @State private var isPurchasing = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // 头部
                    VStack(spacing: 16) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.pbGold)
                        
                        Text("解锁专业版")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                        
                        Text("一次性买断，永久使用")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 40)
                    
                    // 功能列表
                    VStack(alignment: .leading, spacing: 20) {
                        FeatureRow(icon: "infinity", title: "无限记录", subtitle: "不再受每月50单限制")
                        FeatureRow(icon: "icloud.fill", title: "iCloud同步", subtitle: "多设备数据自动同步")
                        FeatureRow(icon: "chart.bar.fill", title: "高级统计", subtitle: "详细的收入分析和趋势图表")
                        FeatureRow(icon: "widget", title: "桌面小组件", subtitle: "锁屏和桌面快速查看排班")
                        FeatureRow(icon: "calendar", title: "完整日历", subtitle: "查看所有历史和未来预约")
                        FeatureRow(icon: "square.and.arrow.up", title: "数据导出", subtitle: "CSV格式导出所有数据")
                    }
                    .padding(.horizontal, 24)
                    
                    // 价格和购买按钮
                    VStack(spacing: 16) {
                        if let product = storeManager.products.first {
                            Text(product.displayPrice)
                                .font(.system(size: 36, weight: .black, design: .rounded))
                                .foregroundStyle(.primary)
                            
                            Text("永久买断，无订阅费用")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.secondary)
                            
                            Button {
                                Task {
                                    await purchase(product)
                                }
                            } label: {
                                HStack {
                                    if isPurchasing {
                                        ProgressView()
                                            .tint(.white)
                                    }
                                    Text(isPurchasing ? "处理中..." : "立即购买")
                                        .font(.system(size: 18, weight: .bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.pbAccent)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .disabled(isPurchasing)
                        } else {
                            Text("加载中...")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // 恢复购买
                    Button("恢复购买") {
                        Task {
                            await restorePurchases()
                        }
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    
                    // 条款
                    VStack(spacing: 8) {
                        Text("购买后即刻解锁所有专业版功能")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.tertiary)
                        
                        Text("支持家庭共享")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.bottom, 40)
                }
            }
            .background(Color.pbBackground.ignoresSafeArea())
            .navigationTitle("专业版")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private func purchase(_ product: Product) async {
        isPurchasing = true
        
        do {
            let success = try await storeManager.purchase(product)
            if success {
                alertTitle = "购买成功"
                alertMessage = "您已成功解锁专业版！所有功能现已可用。"
                showAlert = true
                
                // 延迟关闭
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                dismiss()
            }
        } catch {
            alertTitle = "购买失败"
            alertMessage = "购买过程中出现错误：\(error.localizedDescription)"
            showAlert = true
        }
        
        isPurchasing = false
    }
    
    private func restorePurchases() async {
        do {
            try await storeManager.restorePurchases()
            if storeManager.isProUser {
                alertTitle = "恢复成功"
                alertMessage = "您的购买已恢复！所有专业版功能现已可用。"
            } else {
                alertTitle = "未找到购买"
                alertMessage = "没有找到可恢复的购买记录。"
            }
            showAlert = true
        } catch {
            alertTitle = "恢复失败"
            alertMessage = "恢复购买时出现错误：\(error.localizedDescription)"
            showAlert = true
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(Color.pbAccent)
                .frame(width: 32, height: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#if PAIBAN_ENABLE_PREVIEWS
#Preview {
    PurchaseView()
        .environment(StoreManager.shared)
}
#endif
