import SwiftData
import SwiftUI
import UIKit

struct DashboardView: View {
    @Query(sort: \Appointment.startTime) private var appointments: [Appointment]
    @Query(sort: \Customer.name) private var customers: [Customer]
    @Query(sort: \Technician.sortOrder) private var technicians: [Technician]
    @Binding var showQuickAdd: Bool
    @Binding var quickAddStartTime: Date?
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @AppStorage("workStartHour") private var workStartHour = 9
    @AppStorage("workEndHour") private var workEndHour = 20

    private let calendar = Calendar.current

    private var selectedAppointments: [Appointment] {
        appointments
            .filter { calendar.isDate($0.startTime, inSameDayAs: selectedDate) }
            .sorted { $0.startTime < $1.startTime }
    }

    private var selectedIncome: Double {
        selectedAppointments.filter { $0.status != .cancelled }.reduce(0) { $0 + $1.price }
    }

    private var hasPending: Bool {
        selectedAppointments.contains { $0.status == .pending }
    }

    private var timelineStartHour: Int {
        min(workStartHour, max(workEndHour - 1, workStartHour))
    }

    private var timelineEndHour: Int {
        max(workEndHour, timelineStartHour + 1)
    }

    /// "yyyy-M-d" keys for all non-cancelled appointment days
    private var appointmentDays: Set<String> {
        Set(appointments.filter { $0.status != .cancelled }.map { appt in
            let c = calendar.dateComponents([.year, .month, .day], from: appt.startTime)
            return "\(c.year!)-\(c.month!)-\(c.day!)"
        })
    }

    private var dayLabel: String {
        if calendar.isDateInToday(selectedDate) { return "今日日程" }
        if calendar.isDateInTomorrow(selectedDate) { return "明日预约" }
        if calendar.isDateInYesterday(selectedDate) { return "昨日记录" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEEE"
        return f.string(from: selectedDate)
    }

    var body: some View {
        ScreenScaffold(title: "今日", centeredNavigationTitle: nil, onAdd: { presentQuickAdd(at: nil) }) {
            CalendarStrip(selectedDate: $selectedDate, appointmentDays: appointmentDays)

            HStack(spacing: 14) {
                MetricCard(
                    title: calendar.isDateInToday(selectedDate) ? "预估收入" : "当日收入",
                    value: selectedIncome.yuanText
                )
                MetricCard(title: "预约单数", value: "\(selectedAppointments.count)", suffix: "单")
            }

            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .bottom) {
                    Text(dayLabel)
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundStyle(Color.pbText)
                    Spacer()
                    if hasPending {
                        Text("点击空白直接记单")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.pbMuted)
                            .padding(.bottom, 2)
                    }
                }

                TimelineBoard(
                    appointments: selectedAppointments,
                    customers: customers,
                    technicians: technicians.filter(\.isActive),
                    day: selectedDate,
                    startHour: timelineStartHour,
                    endHour: timelineEndHour,
                    onCreateAppointment: presentQuickAdd(at:)
                )
            }
        }
    }

    private func presentQuickAdd(at date: Date?) {
        quickAddStartTime = date
        showQuickAdd = true
    }
}

private struct TimelineBoard: View {
    let appointments: [Appointment]
    let customers: [Customer]
    let technicians: [Technician]
    let day: Date
    let startHour: Int
    let endHour: Int
    let onCreateAppointment: (Date) -> Void
    @Environment(\.modelContext) private var modelContext
    @State private var moveConflictMessage = ""
    @State private var showMoveConflictAlert = false

    private let hourHeight: CGFloat = 76
    private let leftColumnWidth: CGFloat = 42
    private let minimumLaneWidth: CGFloat = 214
    private let preferredLaneWidth: CGFloat = 238
    private let maximumLaneWidth: CGFloat = 272
    private let laneSpacing: CGFloat = 12

    private var totalMinutes: Int {
        max((endHour - startHour) * 60, 60)
    }

    private var timelineHeight: CGFloat {
        CGFloat(totalMinutes) / 60 * hourHeight
    }

    private var slotDates: [Date] {
        let calendar = Calendar.current
        let start = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: day) ?? day
        let slotCount = totalMinutes / 30
        return (0...slotCount).compactMap { offset in
            guard offset < slotCount else { return nil }
            return calendar.date(byAdding: .minute, value: offset * 30, to: start)
        }
    }

    private var hourDates: [Date] {
        let calendar = Calendar.current
        return (startHour...endHour).compactMap { hour in
            calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
        }
    }

    private var lanes: [TimelineLane] {
        if technicians.isEmpty {
            return [
                TimelineLane(
                    id: "all",
                    title: "全部预约",
                    subtitle: appointments.isEmpty ? "点击空白处记单" : "未设置员工时按时间排",
                    appointments: appointments,
                    tint: Color.pbAccent,
                    isUnassigned: true
                )
            ]
        }

        let namedLanes = technicians.map { technician in
            let laneAppointments = appointments.filter {
                $0.technicianID == technician.id || ($0.technicianID == nil && $0.technicianName == technician.name)
            }
            return TimelineLane(
                id: technician.id.uuidString,
                title: technician.name,
                subtitle: technician.specialty.isEmpty ? "已排班" : technician.specialty,
                appointments: laneAppointments,
                tint: Color.pbAccent,
                isUnassigned: false
            )
        }

        let assignedNames = Set(technicians.map(\.name))
        let unassignedAppointments = appointments.filter {
            if let technicianID = $0.technicianID {
                return technicians.contains(where: { $0.id == technicianID }) == false
            }
            return $0.technicianName.isEmpty || !assignedNames.contains($0.technicianName)
        }

        if unassignedAppointments.isEmpty {
            return namedLanes
        }

        return namedLanes + [
            TimelineLane(
                id: "unassigned",
                title: "未分配",
                subtitle: "任意人员",
                appointments: unassignedAppointments,
                tint: Color.pbGold,
                isUnassigned: true
            )
        ]
    }

    private var isToday: Bool {
        Calendar.current.isDateInToday(day)
    }

    private var nowYPosition: CGFloat? {
        guard isToday else { return nil }
        let now = Date()
        let y = yPosition(for: now)
        guard y >= 0 && y <= timelineHeight else { return nil }
        return y
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label("营业时间", systemImage: "clock")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.pbSubtext)
                Text(String(format: "%02d:00 - %02d:00", startHour, endHour))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.pbAccent)
                Spacer()
                Text("按员工分列，同一时间可并行开单")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.pbMuted)
            }

            GeometryReader { proxy in
                let availableTimelineWidth = max(proxy.size.width - leftColumnWidth - 12, minimumLaneWidth)
                let laneWidth = resolvedLaneWidth(for: availableTimelineWidth)

                HStack(alignment: .top, spacing: 8) {
                    VStack(spacing: 0) {
                        ForEach(Array(hourDates.enumerated()), id: \.offset) { index, hourDate in
                            VStack(spacing: 0) {
                                Text(hourLabel(for: hourDate))
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.pbMuted)
                                    .frame(maxWidth: .infinity, alignment: .trailing)

                                if index != hourDates.count - 1 {
                                    Spacer()
                                }
                            }
                            .frame(height: index == hourDates.count - 1 ? 20 : hourHeight)
                        }
                    }
                    .frame(width: leftColumnWidth, height: timelineHeight, alignment: .top)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: laneSpacing) {
                            ForEach(lanes) { lane in
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(lane.tint)
                                            .frame(width: 6, height: 6)
                                        Text(lane.title)
                                            .font(.system(size: 12, weight: .black, design: .rounded))
                                            .foregroundStyle(Color.pbText)
                                            .lineLimit(1)
                                        Spacer(minLength: 6)
                                        Text("\(lane.appointments.count)单")
                                            .font(.system(size: 9, weight: .bold, design: .rounded))
                                            .foregroundStyle(lane.tint)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(lane.tint.opacity(0.12))
                                            .clipShape(Capsule())
                                    }

                                    Text(lane.subtitle)
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(Color.pbSubtext)
                                        .lineLimit(1)

                                    ZStack(alignment: .topLeading) {
                                        timelineGrid

                                        if let nowYPosition {
                                            TimelineNowIndicator()
                                                .frame(width: laneWidth)
                                                .position(x: laneWidth / 2, y: nowYPosition)
                                        }

                                        ForEach(slotDates, id: \.self) { slotDate in
                                            Button {
                                                onCreateAppointment(slotDate)
                                            } label: {
                                                Color.clear
                                            }
                                            .buttonStyle(.plain)
                                            .frame(width: laneWidth, height: hourHeight / 2)
                                            .position(
                                                x: laneWidth / 2,
                                                y: yPosition(for: slotDate) + hourHeight / 4
                                            )
                                        }

                                        if lane.appointments.isEmpty {
                                            EmptyLaneState(height: timelineHeight)
                                        } else {
                                            let layouts = buildTimelineLayouts(for: lane.appointments)
                                            let maxColumns = layouts.map(\.columnCount).max() ?? 1

                                            ForEach(layouts) { layout in
                                                TimelineAppointmentBlock(
                                                    appointment: layout.appointment,
                                                    customer: customer(for: layout.appointment, in: customers),
                                                    width: blockWidth(for: layout, totalWidth: laneWidth),
                                                    height: blockHeight(for: layout.appointment),
                                                    maxColumns: maxColumns,
                                                    onCreateAppointment: onCreateAppointment,
                                                    onMoveBy: { minutes in
                                                        move(layout.appointment, by: minutes)
                                                    }
                                                )
                                                .frame(
                                                    width: blockWidth(for: layout, totalWidth: laneWidth),
                                                    height: blockHeight(for: layout.appointment)
                                                )
                                                .position(
                                                    x: blockXCenter(for: layout, totalWidth: laneWidth),
                                                    y: blockYCenter(for: layout.appointment)
                                                )
                                            }
                                        }
                                    }
                                    .frame(width: laneWidth, height: timelineHeight, alignment: .topLeading)
                                }
                                .frame(width: laneWidth, alignment: .topLeading)
                            }
                        }
                    }
                    .frame(width: max(proxy.size.width - leftColumnWidth - 8, 120), height: timelineHeight + 38, alignment: .topLeading)
                }
            }
            .frame(height: timelineHeight + 38)
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.pbCardRaised, Color.pbCard],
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
                .stroke(Color.pbLine.opacity(0.52), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.03), radius: 18, x: 0, y: 8)
        .alert("这个时间拖不过去", isPresented: $showMoveConflictAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(moveConflictMessage)
        }
    }

    private var timelineGrid: some View {
        VStack(spacing: 0) {
            ForEach(Array(hourDates.enumerated()), id: \.offset) { index, _ in
                Rectangle()
                    .fill(Color.pbLine.opacity(index.isMultiple(of: 2) ? 0.45 : 0.3))
                    .frame(height: 1)
                if index != hourDates.count - 1 {
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: hourHeight - 1)
                        .overlay(alignment: .top) {
                            Rectangle()
                                .fill(Color.pbLine.opacity(0.18))
                                .frame(height: 1)
                                .offset(y: hourHeight / 2 - 1)
                        }
                }
            }
        }
        .background(Color.pbCardSoft.opacity(0.72))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func hourLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func minutesFromStart(for date: Date) -> CGFloat {
        let calendar = Calendar.current
        let start = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: day) ?? day
        let minutes = date.timeIntervalSince(start) / 60
        return CGFloat(minutes)
    }

    private func yPosition(for slotDate: Date) -> CGFloat {
        minutesFromStart(for: slotDate) / 60 * hourHeight
    }

    private func blockHeight(for appointment: Appointment) -> CGFloat {
        max((minutesFromStart(for: appointment.endTime) - minutesFromStart(for: appointment.startTime)) / 60 * hourHeight - 5, 46)
    }

    private func blockYCenter(for appointment: Appointment) -> CGFloat {
        yPosition(for: appointment.startTime) + blockHeight(for: appointment) / 2 + 3
    }

    private func blockWidth(for layout: TimelineLayout, totalWidth: CGFloat) -> CGFloat {
        let spacing: CGFloat = 8
        let available = totalWidth - spacing * CGFloat(max(layout.columnCount - 1, 0))
        return max((available / CGFloat(layout.columnCount)) - 1, 108)
    }

    private func blockXCenter(for layout: TimelineLayout, totalWidth: CGFloat) -> CGFloat {
        let spacing: CGFloat = 8
        let width = blockWidth(for: layout, totalWidth: totalWidth)
        return width / 2 + CGFloat(layout.columnIndex) * (width + spacing)
    }

    private func resolvedLaneWidth(for availableWidth: CGFloat) -> CGFloat {
        if lanes.count <= 1 {
            return min(max(availableWidth, preferredLaneWidth), maximumLaneWidth + 28)
        }
        let splitWidth = (availableWidth - laneSpacing) / 2
        return min(max(splitWidth, minimumLaneWidth), maximumLaneWidth)
    }

    private func move(_ appointment: Appointment, by minutes: Int) {
        guard minutes != 0 else { return }

        let duration = appointment.endTime.timeIntervalSince(appointment.startTime)
        let proposedStart = appointment.startTime.addingTimeInterval(TimeInterval(minutes * 60))
        let proposedEnd = proposedStart.addingTimeInterval(duration)

        guard fitsWorkingHours(start: proposedStart, end: proposedEnd) else {
            moveConflictMessage = "拖动后的时间超出当天营业时间，请换个位置。"
            showMoveConflictAlert = true
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            return
        }

        if let conflict = conflictingAppointment(for: appointment, proposedStart: proposedStart, proposedEnd: proposedEnd) {
            moveConflictMessage = buildMoveConflictMessage(for: appointment, conflict: conflict, proposedStart: proposedStart, proposedEnd: proposedEnd)
            showMoveConflictAlert = true
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            return
        }

        appointment.startTime = proposedStart
        appointment.endTime = proposedEnd

        if let customer = customer(for: appointment, in: customers) {
            _ = syncCustomerSummary(customer, appointments: appointments)
        }

        try? modelContext.save()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func fitsWorkingHours(start: Date, end: Date) -> Bool {
        let calendar = Calendar.current
        guard let dayStart = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: day),
              let dayEnd = calendar.date(bySettingHour: endHour, minute: 0, second: 0, of: day) else {
            return false
        }
        return start >= dayStart && end <= dayEnd
    }

    private func conflictingAppointment(for appointment: Appointment, proposedStart: Date, proposedEnd: Date) -> Appointment? {
        return ConflictDetectionService.findConflictingAppointment(
            for: appointment,
            in: appointments,
            proposedStart: proposedStart,
            proposedEnd: proposedEnd
        )
    }

    private func buildMoveConflictMessage(for appointment: Appointment, conflict: Appointment, proposedStart: Date, proposedEnd: Date) -> String {
        return ConflictDetectionService.buildConflictMessage(
            for: appointment,
            conflicting: conflict,
            proposedStart: proposedStart,
            proposedEnd: proposedEnd
        )
    }
}

private struct TimelineLane: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let appointments: [Appointment]
    let tint: Color
    let isUnassigned: Bool
}

private struct TimelineLayout: Identifiable {
    let appointment: Appointment
    let columnIndex: Int
    let columnCount: Int

    var id: UUID { appointment.id }
}

private func buildTimelineLayouts(for appointments: [Appointment]) -> [TimelineLayout] {
    let sortedAppointments = appointments.sorted { lhs, rhs in
        if lhs.startTime == rhs.startTime {
            return lhs.endTime < rhs.endTime
        }
        return lhs.startTime < rhs.startTime
    }

    var layouts: [TimelineLayout] = []
    var currentGroup: [Appointment] = []
    var groupEnd: Date?

    func flushGroup() {
        guard !currentGroup.isEmpty else { return }
        let groupLayouts = assignColumns(for: currentGroup)
        layouts.append(contentsOf: groupLayouts)
        currentGroup.removeAll()
        groupEnd = nil
    }

    for appointment in sortedAppointments {
        if let activeGroupEnd = groupEnd, appointment.startTime < activeGroupEnd {
            currentGroup.append(appointment)
            if appointment.endTime > activeGroupEnd {
                groupEnd = appointment.endTime
            }
        } else {
            flushGroup()
            currentGroup = [appointment]
            groupEnd = appointment.endTime
        }
    }

    flushGroup()
    return layouts
}

private func assignColumns(for appointments: [Appointment]) -> [TimelineLayout] {
    var columns: [Date] = []
    var entries: [(Appointment, Int)] = []

    for appointment in appointments {
        var assignedColumn: Int?
        for index in columns.indices {
            if columns[index] <= appointment.startTime {
                assignedColumn = index
                columns[index] = appointment.endTime
                break
            }
        }

        if assignedColumn == nil {
            assignedColumn = columns.count
            columns.append(appointment.endTime)
        }

        entries.append((appointment, assignedColumn ?? 0))
    }

    let columnCount = max(columns.count, 1)
    return entries.map { TimelineLayout(appointment: $0.0, columnIndex: $0.1, columnCount: columnCount) }
}

private struct TimelineAppointmentBlock: View {
    let appointment: Appointment
    let customer: Customer?
    let width: CGFloat
    let height: CGFloat
    let maxColumns: Int
    let onCreateAppointment: (Date) -> Void
    let onMoveBy: (Int) -> Void
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Appointment.startTime) private var allAppointments: [Appointment]
    @Query(sort: \ServicePackage.purchaseDate, order: .reverse) private var packages: [ServicePackage]
    @State private var dragOffset: CGFloat = 0

    private let hourHeight: CGFloat = 76

    private var compact: Bool {
        height < 92 || width < 164
    }

    private var dense: Bool {
        maxColumns >= 3 || width < 124
    }

    private var ultraCompact: Bool {
        height < 72 || width < 138
    }

    var body: some View {
        NavigationLink(value: appointment) {
            VStack(alignment: .leading, spacing: ultraCompact ? 4 : (compact ? 6 : 8)) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    statusChip
                    Spacer(minLength: 4)
                    Text(shortTimeLabel)
                        .font(.system(size: ultraCompact ? 9 : 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.pbSubtext)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                Text(appointment.serviceName)
                    .font(.system(size: ultraCompact ? 14 : (compact ? 15 : 16), weight: .black, design: .rounded))
                    .foregroundStyle(Color.pbText)
                    .lineLimit(ultraCompact ? 2 : (dense ? 3 : 2))

                Text(secondaryLine)
                    .font(.system(size: ultraCompact ? 10 : 11, weight: .semibold))
                    .foregroundStyle(Color.pbSubtext)
                    .lineLimit(ultraCompact ? 2 : 1)

                Spacer(minLength: 0)

                Text(appointment.price.yuanText)
                    .font(.system(size: ultraCompact ? 14 : (compact ? 16 : 18), weight: .black, design: .rounded))
                    .foregroundStyle(Color.pbAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, ultraCompact ? 9 : 11)
            .padding(.vertical, ultraCompact ? 8 : 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                LinearGradient(
                    colors: [Color.pbCardRaised, Color.pbCard],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.pbLine.opacity(0.46), lineWidth: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(appointment.status.color.opacity(0.12), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.018), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .offset(y: dragOffset)
        .simultaneousGesture(
            DragGesture(minimumDistance: 10)
                .onChanged { value in
                    dragOffset = value.translation.height
                }
                .onEnded { value in
                    let rawMinutes = Int((value.translation.height / hourHeight) * 60)
                    let snappedMinutes = snapToQuarterHour(rawMinutes)
                    dragOffset = 0
                    onMoveBy(snappedMinutes)
                }
        )
        .contextMenu {
            if appointment.status == .pending {
                Button {
                    setStatus(.completed)
                } label: {
                    Label("标记完成", systemImage: "checkmark.circle.fill")
                }
                Button(role: .destructive) {
                    setStatus(.cancelled)
                } label: {
                    Label("标记爽约", systemImage: "xmark.circle")
                }
            }
            if appointment.status != .pending {
                Button {
                    setStatus(.pending)
                } label: {
                    Label("恢复待服务", systemImage: "arrow.counterclockwise.circle")
                }
            }
            Button {
                onCreateAppointment(appointment.endTime)
            } label: {
                Label("后面加一单", systemImage: "plus.circle")
            }
        }
    }

    private var shortTimeLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        if ultraCompact {
            return formatter.string(from: appointment.startTime)
        }
        return "\(formatter.string(from: appointment.startTime)) - \(formatter.string(from: appointment.endTime))"
    }

    private var statusChip: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(appointment.status.color)
                .frame(width: 5, height: 5)
            Text(dense ? appointment.status.shortTitle : appointment.status.title)
                .font(.system(size: ultraCompact ? 9 : 10, weight: .bold))
                .foregroundStyle(appointment.status.color)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(appointment.status.color.opacity(0.08))
        .clipShape(Capsule())
    }

    private var secondaryLine: String {
        if appointment.technicianName.isEmpty {
            return appointment.customerName
        }
        return "\(appointment.customerName) · \(appointment.technicianName)"
    }

    private func setStatus(_ status: AppointmentStatus) {
        let previousStatus = appointment.status
        appointment.status = status
        if status == .completed && previousStatus != .completed {
            _ = consumePackageIfPossible(for: appointment, packages: packages)
        }
        if let customer {
            _ = syncCustomerSummary(customer, appointments: allAppointments)
        }
        try? modelContext.save()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func snapToQuarterHour(_ minutes: Int) -> Int {
        guard minutes != 0 else { return 0 }
        let snapped = Int((Double(minutes) / 15).rounded()) * 15
        if snapped == 0 {
            return minutes > 0 ? 15 : -15
        }
        return snapped
    }
}

private extension AppointmentStatus {
    var shortTitle: String {
        switch self {
        case .pending:
            return "待"
        case .completed:
            return "完"
        case .cancelled:
            return "爽"
        }
    }
}

private struct EmptyTimelineState: View {
    let height: CGFloat

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Color.pbAccent)
            Text("当天还没有排班")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.pbText)
            Text("点击右侧任意空白时段，直接带着时间记下一单。")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.pbSubtext)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: height)
    }
}

private struct EmptyLaneState: View {
    let height: CGFloat

    var body: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "plus.circle")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.pbAccent.opacity(0.9))
            Text("空白时段可记单")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.pbSubtext)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: height)
    }
}

private struct TimelineNowIndicator: View {
    var body: some View {
        ZStack(alignment: .leading) {
            Rectangle()
                .fill(Color(red: 0.92, green: 0.38, blue: 0.32).opacity(0.9))
                .frame(height: 2)
            Circle()
                .fill(Color(red: 0.92, green: 0.38, blue: 0.32))
                .frame(width: 10, height: 10)
        }
    }
}
