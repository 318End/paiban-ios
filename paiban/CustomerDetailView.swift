import SwiftData
import SwiftUI

struct CustomerDetailView: View {
    @Bindable var customer: Customer
    @Query private var allAppointments: [Appointment]
    @Query private var allPackages: [ServicePackage]
    @Environment(\.modelContext) private var modelContext
    @State private var isEditing = false
    @State private var showAddPackage = false
    @State private var editingPackage: ServicePackage? = nil

    private var history: [Appointment] {
        allAppointments
            .filter { appointmentBelongs($0, to: customer) }
            .sorted { $0.startTime > $1.startTime }
    }

    private var activePackages: [ServicePackage] {
        allPackages
            .filter { packageBelongs($0, to: customer) }
            .sorted { $0.purchaseDate > $1.purchaseDate }
    }

    private var metrics: CustomerMetrics {
        customerMetrics(for: customer, appointments: allAppointments)
    }

    private var favoriteServiceName: String? {
        let grouped = Dictionary(grouping: history, by: \.serviceName)
        return grouped.max { lhs, rhs in
            if lhs.value.count == rhs.value.count {
                return lhs.key < rhs.key
            }
            return lhs.value.count < rhs.value.count
        }?.key
    }

    private var latestHistoryNote: String? {
        history
            .compactMap { appointment in
                let trimmed = appointment.note.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? nil : trimmed
            }
            .first
    }

    private var hasPreferenceProfile: Bool {
        customer.preferenceSummary != nil || favoriteServiceName != nil || latestHistoryNote != nil
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 18) {
                    AvatarCircle(text: customer.name, size: 70, tint: .pbAccent, imageData: customer.photoData)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            Text(customer.name)
                                .font(.system(size: 26, weight: .black, design: .rounded))
                            if !customer.tag.isEmpty {
                                Text(customer.tag)
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(customer.tag == "VIP" ? Color.pbGold : Color.pbAccent)
                                    .clipShape(Capsule())
                            }
                        }
                        Text(customer.phone.isEmpty ? "未填写手机号" : customer.phone)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.pbSubtext)
                    }
                    Spacer()
                }

                HStack(spacing: 16) {
                    MetricCard(title: "累计消费", value: metrics.totalSpent.yuanText)
                    MetricCard(title: "光临次数", value: "\(metrics.visitCount)", suffix: "次")
                }

                if customer.source != nil || customer.followUpDueDate != nil || customer.followUpSummary != nil {
                    VStack(alignment: .leading, spacing: 12) {
                        if let source = customer.source {
                            PreferenceInfoRow(icon: "megaphone.fill", title: "客户来源", value: source.rawValue)
                        }
                        if let followUpDueDate = customer.followUpDueDate {
                            PreferenceInfoRow(icon: "phone.badge.clock", title: "下次回访", value: followUpDueDate.shortMonthDayText)
                        }
                        if let followUpSummary = customer.followUpSummary {
                            PreferenceInfoRow(icon: "text.bubble.fill", title: "回访备注", value: followUpSummary)
                        }
                    }
                    .padding(20)
                    .background(Color.pbCard)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                if hasPreferenceProfile {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("偏好档案")
                            .font(.system(size: 22, weight: .black, design: .rounded))

                        VStack(alignment: .leading, spacing: 14) {
                            if let preferenceSummary = customer.preferenceSummary {
                                PreferenceInfoRow(icon: "heart.text.square.fill", title: "长期偏好", value: preferenceSummary)
                            }
                            if let favoriteServiceName {
                                PreferenceInfoRow(icon: "sparkles", title: "常做项目", value: favoriteServiceName)
                            }
                            if let latestHistoryNote {
                                PreferenceInfoRow(icon: "clock.arrow.circlepath", title: "最近备注", value: latestHistoryNote)
                            }
                        }
                        .padding(20)
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }

                if !customer.phone.isEmpty {
                    let cleanPhone = customer.phone.filter { $0.isNumber }
                    HStack(spacing: 12) {
                        if let callURL = URL(string: "tel://\(cleanPhone)") {
                            Link(destination: callURL) {
                                Label("拨打电话", systemImage: "phone.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.pbSuccess)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                        if let smsURL = URL(string: "sms:\(cleanPhone)") {
                            Link(destination: smsURL) {
                                Label("发短信", systemImage: "message.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Color.pbAccent)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.pbAccentSoft)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                    }
                }

                if customer.followUpDueDate != nil {
                    HStack(spacing: 12) {
                        Button {
                            customer.lastFollowUpAt = Date()
                            customer.followUpDueDate = nil
                            try? modelContext.save()
                        } label: {
                            Label("标记已回访", systemImage: "checkmark.circle.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Color.pbSuccess)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.pbSuccess.opacity(0.10))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        Button {
                            customer.followUpDueDate = Calendar.current.date(byAdding: .day, value: 7, to: Date())
                            try? modelContext.save()
                        } label: {
                            Label("7天后再跟进", systemImage: "calendar.badge.clock")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Color.pbAccent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.pbAccentSoft)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }

                // MARK: - Service Packages (次卡)
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("次卡 / 储值卡")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                        Spacer()
                        Button {
                            showAddPackage = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(Color.pbAccent)
                                .clipShape(Circle())
                        }
                    }

                    if activePackages.isEmpty {
                        EmptyHint(icon: "ticket", title: "暂无次卡", subtitle: "点击 + 为该客户添加次卡或储值套餐。")
                    } else {
                        VStack(spacing: 12) {
                            ForEach(activePackages) { pkg in
                                PackageCard(package: pkg, onUse: {
                                    pkg.usedCount = min(pkg.usedCount + 1, pkg.totalCount)
                                    try? modelContext.save()
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                }, onEdit: {
                                    editingPackage = pkg
                                }, onDelete: {
                                    modelContext.delete(pkg)
                                    try? modelContext.save()
                                })
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 16) {
                    Text("历史记录")
                        .font(.system(size: 22, weight: .black, design: .rounded))

                    if history.isEmpty {
                        EmptyHint(icon: "clock", title: "暂无消费记录", subtitle: "快速记单后会自动归档到此。")
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(history.enumerated()), id: \.element.id) { index, appointment in
                                NavigationLink(value: appointment) {
                                    HStack(spacing: 14) {
                                        Circle().fill(appointment.status.color).frame(width: 10, height: 10)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(appointment.serviceName)
                                                .font(.system(size: 17, weight: .semibold))
                                                .foregroundStyle(Color.pbText)
                                            Text(appointment.startTime.shortMonthDayText)
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundStyle(Color.pbSubtext)
                                        }
                                        Spacer()
                                        Text(appointment.price.yuanText)
                                            .font(.system(size: 17, weight: .bold, design: .rounded))
                                            .foregroundStyle(Color.pbAccent)
                                    }
                                    .padding(16)
                                }
                                if index != history.count - 1 { Divider().padding(.leading, 36) }
                            }
                        }
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
            .padding(20)
        }
        .background(AppBackdrop().ignoresSafeArea())
        .navigationTitle(customer.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("编辑") { isEditing = true }
                    .foregroundStyle(Color.pbAccent)
            }
        }
        .sheet(isPresented: $isEditing) {
            CustomerEditView(customer: customer)
        }
        .sheet(isPresented: $showAddPackage) {
            PackageAddView(customerName: customer.name, customerID: customer.id)
        }
        .sheet(item: $editingPackage) { pkg in
            PackageAddView(customerName: customer.name, customerID: customer.id, existingPackage: pkg)
        }
    }
}

private struct PreferenceInfoRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.pbAccent)
                .frame(width: 20, height: 20)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.pbSubtext)
                Text(value)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.pbText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }
}

// MARK: - PackageCard

private struct PackageCard: View {
    let package: ServicePackage
    let onUse: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    private var progress: Double {
        guard package.totalCount > 0 else { return 0 }
        return Double(package.usedCount) / Double(package.totalCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(package.serviceName)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.pbText)
                    Text(package.purchaseDate.shortMonthDayText + " 购入 · " + package.purchasePrice.yuanText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.pbSubtext)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(package.remainingCount)")
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(package.isActive ? Color.pbAccent : Color.pbMuted)
                    Text("/ \(package.totalCount) 次")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.pbSubtext)
                }
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.pbLine)
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(package.isActive ? Color.pbAccent : Color.pbMuted)
                        .frame(width: geo.size.width * progress, height: 6)
                }
            }
            .frame(height: 6)

            if !package.note.isEmpty {
                Text(package.note)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.pbSubtext)
            }

            HStack(spacing: 10) {
                Button(action: onUse) {
                    Label("核销一次", systemImage: "checkmark.circle")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(package.isActive ? .white : Color.pbMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(package.isActive ? Color.pbAccent : Color.pbCardInset)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .disabled(!package.isActive)

                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.pbAccent)
                        .frame(width: 38, height: 38)
                        .background(Color.pbAccentSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.red.opacity(0.8))
                        .frame(width: 38, height: 38)
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .padding(18)
        .background(package.isActive ? Color.pbCard : Color.pbCardSoft)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(package.isActive ? Color.pbAccent.opacity(0.25) : Color.pbLine.opacity(0.5), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
