import SwiftUI

// MARK: - AppointmentShareCard

/// A fixed-size card rendered to UIImage via ImageRenderer and shared via ShareSheet.
struct AppointmentShareCard: View {
    let studioName: String
    let appointment: Appointment

    private var dateText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日 EEEE"
        return f.string(from: appointment.startTime)
    }

    private var timeText: String {
        appointment.startTime.formattedTimeRange(to: appointment.endTime)
    }

    var body: some View {
        ZStack {
            // Gradient background
            LinearGradient(
                colors: [Color(red: 0.97, green: 0.94, blue: 1.0), Color(red: 0.91, green: 0.86, blue: 0.99)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Decorative blobs
            Circle()
                .fill(Color.pbAccent.opacity(0.12))
                .frame(width: 260, height: 260)
                .offset(x: 120, y: -100)
            Circle()
                .fill(Color.pbAccent.opacity(0.07))
                .frame(width: 200, height: 200)
                .offset(x: -100, y: 150)

            VStack(alignment: .leading, spacing: 0) {

                // Studio header
                HStack(spacing: 0) {
                    Text(studioName)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundStyle(Color.pbAccent)
                    Spacer()
                    Text("预约确认")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.pbAccent)
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 28)
                .padding(.top, 30)

                // Divider
                Rectangle()
                    .fill(Color.pbAccent.opacity(0.15))
                    .frame(height: 1)
                    .padding(.horizontal, 28)
                    .padding(.top, 16)

                // Main info
                VStack(alignment: .leading, spacing: 20) {
                    // Customer + service
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(appointment.customerName)
                                .font(.system(size: 36, weight: .black, design: .rounded))
                                .foregroundStyle(Color(red: 0.14, green: 0.12, blue: 0.20))
                            Text("您好")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Color(red: 0.45, green: 0.40, blue: 0.55))
                        }
                        Text(appointment.serviceName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color.pbAccent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Color.pbAccent.opacity(0.1))
                            .clipShape(Capsule())
                    }

                    // Date + time block
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("日期", systemImage: "calendar")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color(red: 0.50, green: 0.45, blue: 0.60))
                            Text(dateText)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(red: 0.14, green: 0.12, blue: 0.20))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Color.white.opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        VStack(alignment: .leading, spacing: 4) {
                            Label("时间", systemImage: "clock")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color(red: 0.50, green: 0.45, blue: 0.60))
                            Text(timeText)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(red: 0.14, green: 0.12, blue: 0.20))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Color.white.opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    // Technician + price row
                    HStack(spacing: 16) {
                        if !appointment.technicianName.isEmpty {
                            HStack(spacing: 8) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color.pbAccent)
                                Text(appointment.technicianName)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color(red: 0.14, green: 0.12, blue: 0.20))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.65))
                            .clipShape(Capsule())
                        }
                        Spacer()
                        Text(appointment.price.yuanText)
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundStyle(Color.pbAccent)
                    }

                    // Note (if any)
                    if !appointment.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("备注：\(appointment.note)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color(red: 0.50, green: 0.45, blue: 0.60))
                            .lineLimit(2)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 22)

                Spacer(minLength: 24)

                // Footer
                Rectangle()
                    .fill(Color.pbAccent.opacity(0.12))
                    .frame(height: 1)
                    .padding(.horizontal, 28)

                Text("期待您的光临 · 如需改期请提前联系我们")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(red: 0.55, green: 0.50, blue: 0.65))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 16)
            }
        }
        .frame(width: 375, height: 480)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 24, y: 10)
    }
}
