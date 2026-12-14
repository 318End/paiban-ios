import SwiftData
import SwiftUI

struct CustomersView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Customer.name) private var customers: [Customer]
    @Query(sort: \Appointment.startTime, order: .reverse) private var appointments: [Appointment]
    @State private var searchText = ""
    @State private var isCreatingCustomer = false
    @Binding var showQuickAdd: Bool

    private var filteredCustomers: [Customer] {
        guard !searchText.isEmpty else { return customers }
        return customers.filter { $0.name.localizedCaseInsensitiveContains(searchText) || $0.phone.contains(searchText) }
    }

    private var dormantCustomers: [Customer] {
        guard searchText.isEmpty else { return [] }
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        return customers.filter {
            let metrics = customerMetrics(for: $0, appointments: appointments)
            guard let lastVisit = metrics.lastVisit else { return false }
            return lastVisit < cutoff && metrics.totalSpent > 0
        }
            .sorted {
                (customerMetrics(for: $0, appointments: appointments).lastVisit ?? .distantPast) <
                (customerMetrics(for: $1, appointments: appointments).lastVisit ?? .distantPast)
            }
            .prefix(5)
            .map { $0 }
    }

    private var followUpCustomers: [Customer] {
        guard searchText.isEmpty else { return [] }
        let startOfToday = Calendar.current.startOfDay(for: Date())
        return customers
            .filter {
                guard let dueDate = $0.followUpDueDate else { return false }
                return Calendar.current.startOfDay(for: dueDate) <= startOfToday
            }
            .sorted { ($0.followUpDueDate ?? .distantFuture) < ($1.followUpDueDate ?? .distantFuture) }
    }

    private var groupedCustomers: [(String, [Customer])] {
        Dictionary(grouping: filteredCustomers) { customer in
            String(customer.name.prefix(1)).uppercased()
        }
        .map { ($0.key, $0.value.sorted { $0.name < $1.name }) }
        .sorted { $0.0 < $1.0 }
    }

    var body: some View {
        ScreenScaffold(title: "客户", centeredNavigationTitle: "客户档案", onAdd: { showQuickAdd = true }) {
            HStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.pbSubtext)
                    TextField("搜索客户姓名或手机号", text: $searchText)
                        .textInputAutocapitalization(.never)
                }
                .padding(.horizontal, 16)
                .frame(height: 48)
                .background(Color.pbCardSoft)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.pbLine.opacity(0.55), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button { isCreatingCustomer = true } label: {
                    Image(systemName: "person.fill.badge.plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.pbAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }

            VStack(alignment: .leading, spacing: 24) {
                if filteredCustomers.isEmpty {
                    EmptyHint(icon: "person.crop.circle.badge.questionmark", title: "还没有客户", subtitle: "点击右上角添加第一位客户。")
                } else {
                    if !followUpCustomers.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "phone.badge.clock")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Color.pbAccent)
                                Text("待回访")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Color.pbText)
                                Spacer()
                                Text("\(followUpCustomers.count) 位")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color.pbAccent)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.pbAccentSoft)
                                    .clipShape(Capsule())
                            }

                            VStack(spacing: 10) {
                                ForEach(followUpCustomers.prefix(4)) { customer in
                                    FollowUpRow(
                                        customer: customer,
                                        onDone: {
                                            customer.lastFollowUpAt = Date()
                                            customer.followUpDueDate = nil
                                            try? modelContext.save()
                                        },
                                        onSnooze: {
                                            customer.followUpDueDate = Calendar.current.date(byAdding: .day, value: 7, to: Date())
                                            try? modelContext.save()
                                        }
                                    )
                                }
                            }
                        }
                        .padding(16)
                        .background(Color.pbAccentSoft)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.pbAccent.opacity(0.18), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    // Dormant customers warning
                    if !dormantCustomers.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "moon.zzz.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Color.pbGold)
                                Text("久未光临（30天+）")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Color.pbText)
                                Spacer()
                                Text("\(dormantCustomers.count) 位")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color.pbGold)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.pbGoldSoft)
                                    .clipShape(Capsule())
                            }
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(dormantCustomers) { customer in
                                        NavigationLink(value: customer) {
                                            DormantCustomerChip(customer: customer)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 2)
                                .padding(.vertical, 4)
                            }
                            .scrollClipDisabled()
                        }
                        .padding(16)
                        .background(Color.pbGoldSoft)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.pbGold.opacity(0.25), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    ForEach(groupedCustomers, id: \.0) { letter, group in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(letter)
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(Color.pbSubtext)
                                .padding(.leading, 18)
                            VStack(spacing: 0) {
                                ForEach(Array(group.enumerated()), id: \.element.id) { index, customer in
                                    NavigationLink(value: customer) {
                                        CustomerRow(
                                            customer: customer,
                                            metrics: customerMetrics(for: customer, appointments: appointments)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    if index != group.count - 1 { Divider().padding(.leading, 18) }
                                }
                            }
                            .background(Color.pbCardRaised)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color.pbLine.opacity(0.45), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $isCreatingCustomer) {
            CustomerEditView(customer: nil)
        }
    }
}

private struct CustomerRow: View {
    let customer: Customer
    let metrics: CustomerMetrics

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarCircle(text: customer.name, size: 52, tint: .pbAccent, imageData: customer.photoData)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Text(customer.name)
                        .font(.system(size: 20, weight: .semibold))
                    if !customer.tag.isEmpty {
                        Text(customer.tag)
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundStyle(customer.tag == "VIP" ? Color.pbGold : Color.pbAccent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background((customer.tag == "VIP" ? Color.pbGold : Color.pbAccent).opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    }
                }
                Text(customer.phone.isEmpty ? "未填写手机号" : customer.phone)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.pbSubtext)
                if let source = customer.source {
                    Text(source.rawValue)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.pbAccent)
                }
                if let preferenceSummary = customer.preferenceSummary {
                    Text(preferenceSummary)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.pbAccent)
                        .lineLimit(2)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 10) {
                Text(metrics.totalSpent.yuanText)
                    .font(.system(size: 19, weight: .black, design: .rounded))
                Text(lastVisitLabel)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.pbSubtext)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
    }

    private var lastVisitLabel: String {
        guard let lastVisit = metrics.lastVisit else { return "未到店" }
        return "上次: \(lastVisit.shortMonthDayText)"
    }
}

private struct DormantCustomerChip: View {
    let customer: Customer

    private var daysSince: Int {
        max(0, Calendar.current.dateComponents([.day], from: customer.lastVisit, to: Date()).day ?? 0)
    }

    var body: some View {
        VStack(spacing: 6) {
            AvatarCircle(text: customer.name, size: 44, tint: .pbGold, imageData: customer.photoData)
            Text(customer.name)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.pbText)
                .lineLimit(1)
            Text("\(daysSince)天前")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.pbGold)
        }
        .frame(width: 72)
    }
}

private struct FollowUpRow: View {
    let customer: Customer
    let onDone: () -> Void
    let onSnooze: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            AvatarCircle(text: customer.name, size: 40, tint: .pbAccent, imageData: customer.photoData)
            VStack(alignment: .leading, spacing: 4) {
                Text(customer.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.pbText)
                Text(customer.followUpDueDate.map { "应回访：\($0.shortMonthDayText)" } ?? "待跟进")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.pbSubtext)
            }
            Spacer()
            Button("已回访", action: onDone)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.pbSuccess)
            Button("7天后", action: onSnooze)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.pbAccent)
        }
    }
}
