import Charts
import SwiftData
import SwiftUI

struct LedgerView: View {
    @Query(sort: \Appointment.startTime, order: .reverse) private var appointments: [Appointment]
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query(sort: \Customer.name) private var customers: [Customer]
    @Binding var showQuickAdd: Bool

    @State private var range: LedgerRange = .month
    @State private var anchorDate = Date()
    @State private var selectedPersonName: String?
    @State private var selectedCustomerName: String?
    @State private var selectedSourceRawValue: String?
    @State private var showDateFilter = false
    @State private var showExpenseView = false

    private let calendar = Calendar.current

    private var personOptions: [String] {
        Array(Set(appointments.map(\.technicianName).filter { !$0.isEmpty })).sorted()
    }

    private var customerOptions: [String] {
        Array(Set(appointments.map(\.customerName))).sorted()
    }

    private var sourceOptions: [String] {
        Array(Set(customers.compactMap { $0.source?.rawValue })).sorted()
    }

    private var filteredAppointments: [Appointment] {
        appointments.filter { appointment in
            matchesDate(appointment.startTime)
                && (selectedPersonName == nil || appointment.technicianName == selectedPersonName)
                && (selectedCustomerName == nil || appointment.customerName == selectedCustomerName)
                && (selectedSourceRawValue == nil || customer(for: appointment, in: customers)?.source?.rawValue == selectedSourceRawValue)
        }
    }

    private var completedAppointments: [Appointment] {
        filteredAppointments.filter { $0.status == .completed }
    }

    private var pendingAppointments: [Appointment] {
        filteredAppointments.filter { $0.status == .pending }
    }

    private var cancelledAppointments: [Appointment] {
        filteredAppointments.filter { $0.status == .cancelled }
    }

    private var recentAppointments: [Appointment] {
        Array(filteredAppointments.prefix(6))
    }

    private var income: Double {
        completedAppointments.reduce(0) { $0 + $1.price }
    }

    // Top services by revenue
    private var topServices: [(String, Double, Int)] {
        var map: [String: (Double, Int)] = [:]
        for appt in completedAppointments {
            let existing = map[appt.serviceName] ?? (0, 0)
            map[appt.serviceName] = (existing.0 + appt.price, existing.1 + 1)
        }
        return map
            .map { ($0.key, $0.value.0, $0.value.1) }
            .sorted { $0.1 > $1.1 }
            .prefix(5)
            .map { $0 }
    }

    // Monthly expense total (always current month of anchorDate)
    private var monthlyExpense: Double {
        expenses
            .filter { calendar.isDate($0.date, equalTo: anchorDate, toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }

    private var netProfit: Double { income - monthlyExpense }

    private var receivable: Double {
        openReceivables.reduce(0) { $0 + $1.outstandingAmount }
    }

    private var openReceivables: [ReceivableItem] {
        paiban.receivableItems(from: filteredAppointments)
    }

    private var averageTicket: Double {
        guard !completedAppointments.isEmpty else { return 0 }
        return income / Double(completedAppointments.count)
    }

    private var uniqueCustomerCount: Int {
        Set(completedAppointments.map(\.customerName)).count
    }

    private var topSources: [(String, Double, Int)] {
        var map: [String: (Double, Int)] = [:]
        for appointment in completedAppointments {
            let sourceName = customer(for: appointment, in: customers)?.source?.rawValue ?? "未记录"
            let existing = map[sourceName] ?? (0, 0)
            map[sourceName] = (existing.0 + appointment.price, existing.1 + 1)
        }
        return map
            .map { ($0.key, $0.value.0, $0.value.1) }
            .sorted { $0.1 > $1.1 }
            .prefix(5)
            .map { $0 }
    }

    private var summaryTitle: String {
        switch range {
        case .week:
            return "本周入账"
        case .month:
            return "本月入账"
        case .all:
            return "全部入账"
        }
    }

    private var dateChipLabel: String {
        switch range {
        case .week:
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "M月d日"
            let interval = calendar.dateInterval(of: .weekOfYear, for: anchorDate)
            let start = interval?.start ?? anchorDate
            let end = calendar.date(byAdding: .day, value: 6, to: start) ?? anchorDate
            return "本周 · \(formatter.string(from: start)) - \(formatter.string(from: end))"
        case .month:
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "yyyy年M月"
            return formatter.string(from: anchorDate)
        case .all:
            return "全部时间"
        }
    }

    private var activeFilterCaption: String {
        var parts: [String] = []
        if let selectedPersonName {
            parts.append("人员：\(selectedPersonName)")
        }
        if let selectedCustomerName {
            parts.append("客户：\(selectedCustomerName)")
        }
        if let selectedSourceRawValue {
            parts.append("来源：\(selectedSourceRawValue)")
        }
        return parts.joined(separator: "  ·  ")
    }

    private var chartPoints: [LedgerPoint] {
        switch range {
        case .week:
            return weekChartPoints
        case .month:
            return monthChartPoints
        case .all:
            return allChartPoints
        }
    }

    private var weekChartPoints: [LedgerPoint] {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: anchorDate) else { return [] }
        return (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: interval.start) else { return nil }
            let amount = completedAppointments
                .filter { calendar.isDate($0.startTime, inSameDayAs: date) }
                .reduce(0) { $0 + $1.price }
            return LedgerPoint(date: date, amount: amount)
        }
    }

    private var monthChartPoints: [LedgerPoint] {
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: anchorDate)) ?? anchorDate
        let count = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        return (0..<count).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: monthStart) else { return nil }
            let amount = completedAppointments
                .filter { calendar.isDate($0.startTime, inSameDayAs: date) }
                .reduce(0) { $0 + $1.price }
            return LedgerPoint(date: date, amount: amount)
        }
    }

    private var allChartPoints: [LedgerPoint] {
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: anchorDate)) ?? anchorDate
        return (0..<12).compactMap { offset in
            guard let date = calendar.date(byAdding: .month, value: -11 + offset, to: monthStart) else { return nil }
            let amount = completedAppointments
                .filter { calendar.isDate($0.startTime, equalTo: date, toGranularity: .month) }
                .reduce(0) { $0 + $1.price }
            return LedgerPoint(date: date, amount: amount)
        }
    }

    var body: some View {
        ScreenScaffold(title: "账本", centeredNavigationTitle: "账本", onAdd: { showQuickAdd = true }) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(summaryTitle)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.pbSubtext)
                            Text(income.yuanText)
                                .font(.system(size: 42, weight: .black, design: .rounded))
                                .foregroundStyle(Color.pbText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Text(dateChipLabel)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.pbMuted)
                        }

                        Spacer(minLength: 0)

                        VStack(alignment: .trailing, spacing: 10) {
                            Text("\(completedAppointments.count) 笔入账")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundStyle(Color.pbAccent)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Color.pbAccentSoft)
                                .clipShape(Capsule())

                            if !activeFilterCaption.isEmpty {
                                Text(activeFilterCaption)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.pbSubtext)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            Button {
                                showDateFilter = true
                            } label: {
                                LedgerFilterChip(icon: "calendar", label: dateChipLabel)
                            }
                            .buttonStyle(.plain)

                            Menu {
                                Button("全部人员") { selectedPersonName = nil }
                                ForEach(personOptions, id: \.self) { name in
                                    Button(name) { selectedPersonName = name }
                                }
                            } label: {
                                LedgerFilterChip(icon: "person.2", label: selectedPersonName ?? "全部人员")
                            }

                            Menu {
                                Button("全部客户") { selectedCustomerName = nil }
                                ForEach(customerOptions, id: \.self) { name in
                                    Button(name) { selectedCustomerName = name }
                                }
                            } label: {
                                LedgerFilterChip(icon: "person.crop.circle", label: selectedCustomerName ?? "全部客户")
                            }

                            Menu {
                                Button("全部来源") { selectedSourceRawValue = nil }
                                ForEach(sourceOptions, id: \.self) { name in
                                    Button(name) { selectedSourceRawValue = name }
                                }
                            } label: {
                                LedgerFilterChip(icon: "megaphone", label: selectedSourceRawValue ?? "全部来源")
                            }

                            if selectedPersonName != nil || selectedCustomerName != nil || selectedSourceRawValue != nil || range != .month || !calendar.isDate(anchorDate, equalTo: Date(), toGranularity: .day) {
                                Button {
                                    resetFilters()
                                } label: {
                                    LedgerFilterChip(icon: "arrow.counterclockwise", label: "重置")
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if chartPoints.isEmpty || filteredAppointments.isEmpty {
                        EmptyHint(icon: "chart.line.downtrend.xyaxis", title: "当前筛选没有流水", subtitle: "换个日期、人员或客户试试。")
                    } else {
                        Chart(chartPoints) { point in
                            if range == .all {
                                AreaMark(x: .value("日期", point.date), y: .value("收入", point.amount))
                                    .foregroundStyle(Color.pbAccent.opacity(0.14))
                                LineMark(x: .value("日期", point.date), y: .value("收入", point.amount))
                                    .foregroundStyle(Color.pbAccent)
                                    .lineStyle(.init(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            } else {
                                BarMark(x: .value("日期", point.date), y: .value("收入", point.amount))
                                    .foregroundStyle(Color.pbAccent.opacity(0.88))
                            }
                        }
                        .chartYAxis(.hidden)
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: range == .week ? 7 : 5)) { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0))
                                AxisTick(stroke: StrokeStyle(lineWidth: 0))
                                AxisValueLabel {
                                    if let date = value.as(Date.self) {
                                        Text(axisLabel(for: date))
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(Color.pbMuted)
                                    }
                                }
                            }
                        }
                        .chartPlotStyle { plot in
                            plot
                                .background(Color.pbCardInset)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .frame(height: 188)
                    }
                }
                .padding(22)
                .background(
                    LinearGradient(
                        colors: [Color.pbCardRaised, Color.pbCardSoft],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.white.opacity(0.92), lineWidth: 1)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.pbLine.opacity(0.58), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.038), radius: 22, x: 0, y: 10)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    LedgerStatCard(
                        icon: "banknote",
                        tint: .pbInfoSoft,
                        title: "待收金额",
                        value: receivable.yuanText
                    )
                    LedgerStatCard(
                        icon: "xmark.circle",
                        tint: .pbWarningSoft,
                        title: "爽约单数",
                        value: "\(cancelledAppointments.count) 单"
                    )
                    LedgerStatCard(
                        icon: "chart.bar.doc.horizontal",
                        tint: .pbAccentSoft,
                        title: "客单均价",
                        value: averageTicket.yuanText
                    )
                    LedgerStatCard(
                        icon: "person.3.sequence",
                        tint: .pbInfoSoft,
                        title: "到店客户",
                        value: "\(uniqueCustomerCount) 位"
                    )
                }

                // Expense & profit row (month only)
                if range == .month {
                    HStack(spacing: 14) {
                        Button { showExpenseView = true } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 6) {
                                    Image(systemName: "cart.fill")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(Color(red: 0.78, green: 0.40, blue: 0.38))
                                    Text("本月支出")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Color.pbSubtext)
                                }
                                Text(monthlyExpense.yuanText)
                                    .font(.system(size: 22, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.pbText)
                                Text("点击管理 →")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Color.pbMuted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .background(Color.pbCard)
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.pbLine.opacity(0.6), lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 6) {
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color.pbSuccess)
                                Text("预估利润")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.pbSubtext)
                            }
                            Text(netProfit.yuanText)
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .foregroundStyle(netProfit >= 0 ? Color.pbSuccess : Color(red: 0.78, green: 0.40, blue: 0.38))
                            Text("收入 − 支出")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.pbMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .background(Color.pbCard)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.pbLine.opacity(0.6), lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }

                if !openReceivables.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("待收款")
                            .font(.system(size: 22, weight: .black, design: .rounded))

                        VStack(spacing: 0) {
                            ForEach(Array(openReceivables.prefix(5).enumerated()), id: \.element.id) { index, item in
                                NavigationLink(value: item.appointment) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(item.appointment.customerName)
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundStyle(Color.pbText)
                                            Text(item.appointment.serviceName)
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundStyle(Color.pbSubtext)
                                        }
                                        Spacer()
                                        Text(item.outstandingAmount.yuanText)
                                            .font(.system(size: 16, weight: .black, design: .rounded))
                                            .foregroundStyle(Color.pbSuccess)
                                    }
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 14)
                                }
                                .buttonStyle(.plain)
                                if index != min(openReceivables.count, 5) - 1 {
                                    Divider().padding(.leading, 18)
                                }
                            }
                        }
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }

                // Service ranking
                if !topServices.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("项目排行")
                            .font(.system(size: 22, weight: .black, design: .rounded))

                        VStack(spacing: 0) {
                            ForEach(Array(topServices.enumerated()), id: \.offset) { index, item in
                                let (name, revenue, count) = item
                                HStack(spacing: 14) {
                                    Text("\(index + 1)")
                                        .font(.system(size: 15, weight: .black, design: .rounded))
                                        .foregroundStyle(index == 0 ? Color.pbGold : Color.pbMuted)
                                        .frame(width: 22)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(name)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(Color.pbText)
                                        Text("\(count) 单")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Color.pbSubtext)
                                    }
                                    Spacer()
                                    Text(revenue.yuanText)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.pbAccent)
                                }
                                .padding(.horizontal, 18)
                                .padding(.vertical, 14)
                                if index != topServices.count - 1 {
                                    Divider().padding(.leading, 54)
                                }
                            }
                        }
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }

                if !topSources.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("来源排行")
                            .font(.system(size: 22, weight: .black, design: .rounded))

                        VStack(spacing: 0) {
                            ForEach(Array(topSources.enumerated()), id: \.offset) { index, item in
                                let (name, revenue, count) = item
                                HStack(spacing: 14) {
                                    Text("\(index + 1)")
                                        .font(.system(size: 15, weight: .black, design: .rounded))
                                        .foregroundStyle(index == 0 ? Color.pbGold : Color.pbMuted)
                                        .frame(width: 22)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(name)
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("\(count) 单")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Color.pbSubtext)
                                    }
                                    Spacer()
                                    Text(revenue.yuanText)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.pbAccent)
                                }
                                .padding(.horizontal, 18)
                                .padding(.vertical, 14)
                                if index != topSources.count - 1 {
                                    Divider().padding(.leading, 54)
                                }
                            }
                        }
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }

                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text("近期流水")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(Color.pbText)

                        Spacer()

                        NavigationLink("查看全部") {
                            LedgerListView(appointments: filteredAppointments)
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.pbAccent)
                    }

                    if recentAppointments.isEmpty {
                        EmptyHint(icon: "doc.text.magnifyingglass", title: "还没有匹配的流水", subtitle: "筛选条件过窄时，这里会显示为空。")
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(recentAppointments.enumerated()), id: \.element.id) { index, appointment in
                                NavigationLink(value: appointment) {
                                    LedgerRow(appointment: appointment)
                                }
                                .buttonStyle(.plain)

                                if index != recentAppointments.count - 1 {
                                    Divider().padding(.leading, 76)
                                }
                            }
                        }
                        .background(
                            LinearGradient(
                                colors: [Color.pbCardRaised, Color.pbCard],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(Color.white.opacity(0.90), lineWidth: 1)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(Color.pbLine.opacity(0.52), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: .black.opacity(0.03), radius: 18, x: 0, y: 8)
                    }
                }
            }
        }
        .sheet(isPresented: $showDateFilter) {
            LedgerDateFilterSheet(range: $range, anchorDate: $anchorDate)
        }
        .sheet(isPresented: $showExpenseView) {
            NavigationStack {
                ExpenseView()
            }
            .presentationDetents([.large])
            .presentationCornerRadius(28)
        }
    }

    private func matchesDate(_ date: Date) -> Bool {
        switch range {
        case .week:
            return calendar.isDate(date, equalTo: anchorDate, toGranularity: .weekOfYear)
        case .month:
            return calendar.isDate(date, equalTo: anchorDate, toGranularity: .month)
        case .all:
            return true
        }
    }

    private func axisLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        switch range {
        case .week:
            formatter.dateFormat = "E"
        case .month:
            formatter.dateFormat = "d"
        case .all:
            formatter.dateFormat = "M月"
        }
        return formatter.string(from: date)
    }

    private func resetFilters() {
        range = .month
        anchorDate = Date()
        selectedPersonName = nil
        selectedCustomerName = nil
        selectedSourceRawValue = nil
    }
}

enum LedgerRange: String, CaseIterable, Identifiable {
    case week
    case month
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week:
            return "本周"
        case .month:
            return "本月"
        case .all:
            return "全部"
        }
    }
}

private struct LedgerPoint: Identifiable {
    let id = UUID()
    let date: Date
    let amount: Double
}

private struct LedgerFilterChip: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
            Text(label)
                .font(.system(size: 14, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(Color.pbText)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.pbCardSoft)
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.88), lineWidth: 1)
        )
        .overlay(
            Capsule()
                .stroke(Color.pbLine.opacity(0.55), lineWidth: 1)
        )
        .clipShape(Capsule())
    }
}

private struct LedgerStatCard: View {
    let icon: String
    let tint: Color
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(tint)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.white.opacity(0.78), lineWidth: 1)
                    )
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.pbAccent)
            }
            .frame(width: 40, height: 40)

            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.pbSubtext)

            Text(value)
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(Color.pbText)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.pbCardSoft)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.90), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.pbLine.opacity(0.50), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.026), radius: 14, x: 0, y: 7)
    }
}

private struct LedgerRow: View {
    let appointment: Appointment

    var body: some View {
        HStack(spacing: 14) {
            AvatarCircle(text: appointment.customerName, size: 40, tint: appointment.status == .completed ? .pbAccent : appointment.status.color)

            VStack(alignment: .leading, spacing: 5) {
                Text(appointment.serviceName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.pbText)
                    .lineLimit(1)

                Text(detailLine)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.pbSubtext)
                    .lineLimit(1)

                Text(dateLine)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.pbMuted)
            }

            Spacer(minLength: 12)

            VStack(alignment: .trailing, spacing: 5) {
                Text(amountText)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(amountColor)
                    .lineLimit(1)

                Text(appointment.status.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(appointment.status.color)
            }
        }
        .padding(18)
    }

    private var detailLine: String {
        if appointment.technicianName.isEmpty {
            return appointment.customerName
        }
        return "\(appointment.customerName) · \(appointment.technicianName)"
    }

    private var dateLine: String {
        "\(appointment.startTime.shortMonthDayText) · \(appointment.startTime.formattedTimeRange(to: appointment.endTime))"
    }

    private var amountText: String {
        switch appointment.status {
        case .completed:
            return "+\(appointment.price.yuanText.replacingOccurrences(of: "¥", with: ""))"
        case .pending:
            return appointment.price.yuanText
        case .cancelled:
            return "-"
        }
    }

    private var amountColor: Color {
        switch appointment.status {
        case .completed:
            return .pbAccent
        case .pending:
            return .pbText
        case .cancelled:
            return .pbMuted
        }
    }
}

private struct LedgerDateFilterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var range: LedgerRange
    @Binding var anchorDate: Date

    var body: some View {
        NavigationStack {
            Form {
                Section("统计范围") {
                    Picker("范围", selection: $range) {
                        ForEach(LedgerRange.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if range != .all {
                    Section(range == .week ? "选择任意一天，按所在周统计" : "选择任意日期，按所在月统计") {
                        DatePicker("日期", selection: $anchorDate, displayedComponents: .date)
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                            .datePickerStyle(.graphical)
                    }
                } else {
                    Section {
                        Text("全部时间会展示最近 12 个月的入账趋势。")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.pbSubtext)
                    }
                }
            }
            .navigationTitle("筛选日期")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(Color.pbAccent)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(28)
    }
}
