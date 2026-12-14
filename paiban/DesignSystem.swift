import Observation
import SwiftUI
import UIKit

extension Color {
    // Porcelain white + mineral blue + muted champagne
    static let pbAccent = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.456, green: 0.578, blue: 0.771, alpha: 1) :
        UIColor(red: 0.356, green: 0.478, blue: 0.671, alpha: 1) })
    static let pbAccent2 = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.661, green: 0.727, blue: 0.861, alpha: 1) :
        UIColor(red: 0.561, green: 0.627, blue: 0.761, alpha: 1) })
    static let pbAccentSoft = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.129, green: 0.142, blue: 0.168, alpha: 1) :
        UIColor(red: 0.929, green: 0.942, blue: 0.968, alpha: 1) })
    static let pbBackground = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.107, green: 0.111, blue: 0.118, alpha: 1) :
        UIColor(red: 0.967, green: 0.971, blue: 0.978, alpha: 1) })
    static let pbCard = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.153, green: 0.154, blue: 0.157, alpha: 1) :
        UIColor(red: 0.993, green: 0.994, blue: 0.997, alpha: 1) })
    static let pbCardRaised = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.198, green: 0.199, blue: 0.200, alpha: 1) :
        UIColor(red: 0.998, green: 0.999, blue: 1.000, alpha: 1) })
    static let pbCardSoft = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.144, green: 0.148, blue: 0.155, alpha: 1) :
        UIColor(red: 0.984, green: 0.988, blue: 0.995, alpha: 1) })
    static let pbCardInset = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.116, green: 0.123, blue: 0.135, alpha: 1) :
        UIColor(red: 0.956, green: 0.963, blue: 0.975, alpha: 1) })
    static let pbText = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.921, green: 0.943, blue: 0.992, alpha: 1) :
        UIColor(red: 0.121, green: 0.143, blue: 0.192, alpha: 1) })
    static let pbSubtext = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.635, green: 0.663, blue: 0.737, alpha: 1) :
        UIColor(red: 0.435, green: 0.463, blue: 0.537, alpha: 1) })
    static let pbLine = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.258, green: 0.278, blue: 0.314, alpha: 1) :
        UIColor(red: 0.858, green: 0.878, blue: 0.914, alpha: 1) })
    static let pbMuted = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.496, green: 0.535, blue: 0.614, alpha: 1) :
        UIColor(red: 0.596, green: 0.635, blue: 0.714, alpha: 1) })
    static let pbSuccess = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.523, green: 0.731, blue: 0.685, alpha: 1) :
        UIColor(red: 0.423, green: 0.631, blue: 0.585, alpha: 1) })
    static let pbWarningSoft = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.158, green: 0.143, blue: 0.113, alpha: 1) :
        UIColor(red: 0.958, green: 0.943, blue: 0.913, alpha: 1) })
    static let pbInfoSoft = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.128, green: 0.147, blue: 0.174, alpha: 1) :
        UIColor(red: 0.928, green: 0.947, blue: 0.974, alpha: 1) })
    static let pbSageSoft = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.106, green: 0.129, blue: 0.115, alpha: 1) :
        UIColor(red: 0.906, green: 0.929, blue: 0.915, alpha: 1) })
    static let pbStoneSoft = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.132, green: 0.128, blue: 0.120, alpha: 1) :
        UIColor(red: 0.932, green: 0.928, blue: 0.920, alpha: 1) })
    static let pbGold = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.774, green: 0.669, blue: 0.480, alpha: 1) :
        UIColor(red: 0.674, green: 0.569, blue: 0.380, alpha: 1) })
    static let pbGoldSoft = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ?
        UIColor(red: 0.159, green: 0.145, blue: 0.113, alpha: 1) :
        UIColor(red: 0.959, green: 0.945, blue: 0.913, alpha: 1) })
}

extension Double {
    var yuanText: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "CNY"
        formatter.currencySymbol = "¥"
        formatter.maximumFractionDigits = truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
        return formatter.string(from: NSNumber(value: self)) ?? "¥0"
    }
}

extension Date {
    func formattedTimeRange(to endTime: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "\(formatter.string(from: self)) - \(formatter.string(from: endTime))"
    }

    var shortMonthDayText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月d日"
        return formatter.string(from: self)
    }
}

// MARK: - AppBackdrop

struct AppBackdrop: View {
    var body: some View {
        ZStack {
            Color.pbBackground

            LinearGradient(
                colors: [
                    Color(red: 0.82, green: 0.88, blue: 0.94).opacity(0.28),
                    Color(red: 0.90, green: 0.92, blue: 0.97).opacity(0.22),
                    Color(red: 0.97, green: 0.97, blue: 0.99).opacity(0.14)
                ],
                startPoint: .topLeading,
                endPoint: .topTrailing
            )
            .mask(
                LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .bottom)
            )

            Circle()
                .fill(Color(red: 0.83, green: 0.89, blue: 0.95).opacity(0.24))
                .frame(width: 380, height: 380)
                .blur(radius: 72)
                .offset(x: -148, y: -238)

            Circle()
                .fill(Color(red: 0.89, green: 0.90, blue: 0.96).opacity(0.14))
                .frame(width: 340, height: 340)
                .blur(radius: 84)
                .offset(x: 45, y: -190)

            Circle()
                .fill(Color(red: 0.95, green: 0.94, blue: 0.91).opacity(0.12))
                .frame(width: 320, height: 320)
                .blur(radius: 80)
                .offset(x: 165, y: -200)

            Circle()
                .fill(Color.white.opacity(0.55))
                .frame(width: 420, height: 420)
                .blur(radius: 120)
                .offset(y: 120)
        }
    }
}

// MARK: - ScreenScaffold

struct ScreenScaffold<Content: View>: View {
    let title: String
    var centeredNavigationTitle: String? = nil
    var showsAddButton: Bool = true
    var onAdd: (() -> Void)? = nil
    @ViewBuilder var content: Content

    @AppStorage("avatarInitial") private var avatarInitial = "美"
    @Environment(AvatarStore.self) private var avatarStore

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 28) {
                Text(title)
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(Color.pbText)
                    .padding(.top, 10)
                content
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 108)
        }
        .background(AppBackdrop().ignoresSafeArea())
        .toolbarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: 14) {
                    AvatarCircle(
                        text: avatarInitial,
                        size: 34,
                        tint: .pbAccent,
                        imageData: avatarStore.photoData,
                        useGradient: avatarStore.photoData == nil
                    )
                    .overlay(Circle().stroke(Color.pbAccentSoft, lineWidth: 1.5))
                    if let centeredNavigationTitle {
                        Text(centeredNavigationTitle)
                            .font(.system(size: 25, weight: .black, design: .rounded))
                            .foregroundStyle(Color.pbText)
                    }
                }
            }

            if showsAddButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { onAdd?() }) {
                        Image(systemName: "plus")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundStyle(Color.pbAccent)
                            .frame(width: 36, height: 36)
                            .background(Color.pbCard.opacity(0.92))
                            .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 1.4))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("快速记单")
                }
            }
        }
    }
}

// MARK: - MetricCard

struct MetricCard: View {
    let title: String
    let value: String
    var suffix: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.pbSubtext)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value)
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(Color.pbText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                if !suffix.isEmpty {
                    Text(suffix)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(Color.pbSubtext)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(
            LinearGradient(
                colors: [Color.pbCardRaised, Color.pbCardSoft],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.92), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.pbLine.opacity(0.60), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.038), radius: 22, x: 0, y: 12)
    }
}

// MARK: - AvatarStore

@Observable
final class AvatarStore {
    var photoData: Data?

    init() {
        photoData = UserDefaults.standard.data(forKey: "avatarPhotoData")
    }

    func setPhoto(_ data: Data?) {
        photoData = data
        UserDefaults.standard.set(data, forKey: "avatarPhotoData")
    }

    func clearPhoto() {
        photoData = nil
        UserDefaults.standard.removeObject(forKey: "avatarPhotoData")
    }
}

// MARK: - AvatarCircle

struct AvatarCircle: View {
    let text: String
    var size: CGFloat = 42
    var tint: Color = .pbAccent
    var imageData: Data? = nil
    /// When true, shows the premium gradient fill instead of the flat tint bg
    var useGradient: Bool = false

    var body: some View {
        Group {
            if let data = imageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else if useGradient {
                ZStack {
                    Circle().fill(LinearGradient(
                        colors: [Color.pbAccent, Color.pbAccent2],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    Text(String(text.prefix(1)))
                        .font(.system(size: size * 0.42, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
            } else {
                ZStack {
                    Circle().fill(tint.opacity(0.12))
                    Text(String(text.prefix(1)))
                        .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                        .foregroundStyle(tint)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

// MARK: - EmptyHint

struct EmptyHint: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Color.pbAccent)
            Text(title)
                .font(.system(size: 20, weight: .bold))
            Text(subtitle)
                .font(.system(size: 15))
                .foregroundStyle(Color.pbSubtext)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color.pbCard)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - CalendarStrip (compact week strip ↔ full month grid)

struct CalendarStrip: View {
    @Binding var selectedDate: Date
    var appointmentDays: Set<String> = []

    @State private var isExpanded = false
    @State private var displayYear: Int
    @State private var displayMonth: Int

    private let cal = Calendar.current
    private let weekHeaders = ["一", "二", "三", "四", "五", "六", "日"]

    init(selectedDate: Binding<Date>, appointmentDays: Set<String> = []) {
        _selectedDate = selectedDate
        self.appointmentDays = appointmentDays
        let comps = Calendar.current.dateComponents([.year, .month], from: selectedDate.wrappedValue)
        _displayYear = State(initialValue: comps.year ?? 2026)
        _displayMonth = State(initialValue: comps.month ?? 4)
    }

    private var monthStart: Date {
        cal.date(from: DateComponents(year: displayYear, month: displayMonth, day: 1)) ?? Date()
    }

    private var daysInMonth: Int {
        cal.range(of: .day, in: .month, for: monthStart)?.count ?? 30
    }

    private var firstWeekdayOffset: Int {
        let raw = cal.component(.weekday, from: monthStart)
        return (raw - 2 + 7) % 7
    }

    private var monthLabel: String { "\(displayYear)年\(displayMonth)月" }

    private var selectedLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: selectedDate)
    }

    private func dayKey(_ day: Int) -> String { "\(displayYear)-\(displayMonth)-\(day)" }

    private func dayKeyForDate(_ date: Date) -> String {
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        return "\(comps.year!)-\(comps.month!)-\(comps.day!)"
    }

    private func weekdayLabel(for date: Date) -> String {
        let weekday = cal.component(.weekday, from: date)
        return ["日", "一", "二", "三", "四", "五", "六"][weekday - 1]
    }

    private var currentWeekDays: [Date] {
        let weekday = cal.component(.weekday, from: selectedDate)
        let fromMonday = (weekday - 2 + 7) % 7
        guard let monday = cal.date(byAdding: .day, value: -fromMonday, to: cal.startOfDay(for: selectedDate)) else {
            return []
        }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(monthLabel)
                        .font(.system(size: 19, weight: .black, design: .rounded))
                        .foregroundStyle(Color.pbText)
                    Text(selectedLabel)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.pbSubtext)
                }

                Spacer(minLength: 8)

                Button { jumpToToday() } label: {
                    Text("今天")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.pbAccent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.pbCardSoft)
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.88), lineWidth: 1)
                        )
                        .clipShape(Capsule())
                }

                HStack(spacing: 6) {
                    CalNavButton(icon: "chevron.left") { prevPeriod() }
                    CalNavButton(icon: "chevron.right") { nextPeriod() }
                }

                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(isExpanded ? "收起" : "月历")
                            .font(.system(size: 12, weight: .bold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    }
                    .foregroundStyle(Color.pbAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.pbCardSoft)
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.88), lineWidth: 1)
                    )
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, isExpanded ? 10 : 14)

            if isExpanded {
                HStack(spacing: 0) {
                    ForEach(weekHeaders, id: \.self) { header in
                        Text(header)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.pbMuted)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 6)

                let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(0..<firstWeekdayOffset, id: \.self) { i in
                        Color.clear.frame(height: 44)
                            .id(-(i + 1))
                    }
                    ForEach(1...max(1, daysInMonth), id: \.self) { day in
                        let date = cal.date(from: DateComponents(year: displayYear, month: displayMonth, day: day)) ?? Date()
                        CalMonthDayCell(
                            day: day,
                            isSelected: cal.isDate(date, inSameDayAs: selectedDate),
                            isToday: cal.isDateInToday(date),
                            hasAppointment: appointmentDays.contains(dayKey(day)),
                            dimmed: cal.startOfDay(for: date) < cal.startOfDay(for: Date())
                        ) {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                selectedDate = date
                                isExpanded = false
                            }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 14)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .move(edge: .top)),
                    removal: .opacity.combined(with: .move(edge: .top))
                ))
            } else {
                HStack(spacing: 8) {
                    ForEach(currentWeekDays, id: \.self) { date in
                        CalWeekCell(
                            weekday: weekdayLabel(for: date),
                            day: cal.component(.day, from: date),
                            isSelected: cal.isDate(date, inSameDayAs: selectedDate),
                            isToday: cal.isDateInToday(date),
                            hasAppointment: appointmentDays.contains(dayKeyForDate(date)),
                            dimmed: cal.startOfDay(for: date) < cal.startOfDay(for: Date())
                        ) {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                selectedDate = date
                            }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 14)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .move(edge: .bottom)),
                    removal: .opacity.combined(with: .move(edge: .bottom))
                ))
            }
        }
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
                .stroke(Color.pbLine.opacity(0.62), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 22, x: 0, y: 10)
        .onChange(of: selectedDate) { _, newDate in
            let comps = cal.dateComponents([.year, .month], from: newDate)
            if let year = comps.year, let month = comps.month, year != displayYear || month != displayMonth {
                withAnimation(.spring(response: 0.3)) {
                    displayYear = year
                    displayMonth = month
                }
            }
        }
    }

    private func jumpToToday() {
        let today = cal.startOfDay(for: Date())
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            selectedDate = today
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func prevPeriod() {
        if isExpanded {
            withAnimation(.spring(response: 0.3)) {
                if displayMonth == 1 {
                    displayMonth = 12
                    displayYear -= 1
                } else {
                    displayMonth -= 1
                }
            }
        } else if let date = cal.date(byAdding: .weekOfYear, value: -1, to: selectedDate) {
            withAnimation(.spring(response: 0.3)) {
                selectedDate = date
            }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func nextPeriod() {
        if isExpanded {
            withAnimation(.spring(response: 0.3)) {
                if displayMonth == 12 {
                    displayMonth = 1
                    displayYear += 1
                } else {
                    displayMonth += 1
                }
            }
        } else if let date = cal.date(byAdding: .weekOfYear, value: 1, to: selectedDate) {
            withAnimation(.spring(response: 0.3)) {
                selectedDate = date
            }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

private struct CalNavButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.pbAccent)
                .frame(width: 30, height: 30)
                .background(Color.pbCardInset)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.88), lineWidth: 1))
                .overlay(Circle().stroke(Color.pbLine.opacity(0.52), lineWidth: 1))
        }
    }
}

private struct CalWeekCell: View {
    let weekday: String
    let day: Int
    let isSelected: Bool
    let isToday: Bool
    let hasAppointment: Bool
    let dimmed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Text(weekday)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.78) : Color.pbMuted)

                Text("\(day)")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(
                        isSelected ? .white : (isToday ? Color.pbAccent : (dimmed ? Color.pbText.opacity(0.35) : Color.pbText))
                    )

                Circle()
                    .fill(isSelected ? Color.white : Color.pbAccent2)
                    .frame(width: 5, height: 5)
                    .opacity(hasAppointment ? 1 : 0)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 76)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.pbAccent, Color.pbAccent2],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                } else if isToday {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.pbCardSoft)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.pbLine.opacity(0.72), lineWidth: 1)
                        )
                }
            }
        }
        .buttonStyle(.plain)
    }
}

private struct CalMonthDayCell: View {
    let day: Int
    let isSelected: Bool
    let isToday: Bool
    let hasAppointment: Bool
    let dimmed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(LinearGradient(
                                colors: [Color.pbAccent, Color.pbAccent2],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 34, height: 34)
                            .shadow(color: Color.pbAccent.opacity(0.22), radius: 8, y: 4)
                    } else if isToday {
                        Circle()
                            .stroke(Color.pbAccent, lineWidth: 1.2)
                            .frame(width: 34, height: 34)
                    }

                    Text("\(day)")
                        .font(.system(
                            size: 14,
                            weight: isSelected ? .black : (isToday ? .bold : .regular),
                            design: .rounded
                        ))
                        .foregroundStyle(
                            isSelected ? .white : (isToday ? Color.pbAccent : (dimmed ? Color.pbText.opacity(0.32) : Color.pbText))
                        )
                }

                Circle()
                    .fill(isSelected ? Color.white : Color.pbAccent2)
                    .frame(width: 4, height: 4)
                    .opacity(hasAppointment ? 1 : 0)
            }
            .frame(height: 44)
        }
        .buttonStyle(.plain)
    }
}
