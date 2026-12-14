import SwiftUI

struct LedgerListView: View {
    let appointments: [Appointment]

    private var grouped: [LedgerMonthSection] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月"

        let groupedItems = Dictionary(grouping: appointments) { appointment in
            calendar.date(from: calendar.dateComponents([.year, .month], from: appointment.startTime)) ?? appointment.startTime
        }

        return groupedItems
            .map { date, items in
                LedgerMonthSection(
                    title: formatter.string(from: date),
                    monthDate: date,
                    appointments: items.sorted { $0.startTime > $1.startTime }
                )
            }
            .sorted { $0.monthDate > $1.monthDate }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                if appointments.isEmpty {
                    EmptyHint(icon: "tray", title: "没有流水记录", subtitle: "当前筛选条件下没有可展示的账目。")
                } else {
                    ForEach(grouped) { section in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(section.title)
                                    .font(.system(size: 16, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.pbText)

                                Spacer()

                                Text(section.totalIncome.yuanText)
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.pbAccent)
                            }

                            VStack(spacing: 0) {
                                ForEach(Array(section.appointments.enumerated()), id: \.element.id) { index, appointment in
                                    NavigationLink(value: appointment) {
                                        LedgerHistoryRow(appointment: appointment)
                                    }
                                    .buttonStyle(.plain)

                                    if index != section.appointments.count - 1 {
                                        Divider().padding(.leading, 74)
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
                                    .stroke(Color.pbLine.opacity(0.50), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .shadow(color: .black.opacity(0.026), radius: 16, x: 0, y: 8)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 32)
        }
        .background(AppBackdrop().ignoresSafeArea())
        .navigationTitle("流水明细")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct LedgerMonthSection: Identifiable {
    let id = UUID()
    let title: String
    let monthDate: Date
    let appointments: [Appointment]

    var totalIncome: Double {
        appointments.filter { $0.status == .completed }.reduce(0) { $0 + $1.price }
    }
}

private struct LedgerHistoryRow: View {
    let appointment: Appointment

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(appointment.status.color.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: iconName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(appointment.status.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(appointment.serviceName)
                    .font(.system(size: 16, weight: .semibold))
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

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(amountText)
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .foregroundStyle(amountColor)
                Text(appointment.status.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(appointment.status.color)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private var iconName: String {
        switch appointment.status {
        case .completed:
            return "checkmark"
        case .pending:
            return "clock"
        case .cancelled:
            return "xmark"
        }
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