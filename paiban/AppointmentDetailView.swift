import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct AppointmentDetailView: View {
    @Bindable var appointment: Appointment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Appointment.startTime) private var allAppointments: [Appointment]
    @Query(sort: \Customer.name) private var customers: [Customer]
    @Query(sort: \Technician.sortOrder) private var technicians: [Technician]
    @Query(sort: \ServicePackage.purchaseDate, order: .reverse) private var packages: [ServicePackage]
    @State private var showDeleteConfirm = false
    @State private var previousStartTime = Date()
    @State private var previousEndTime = Date()
    @State private var conflictMessage = ""
    @State private var showConflictAlert = false
    @State private var isRestoringSchedule = false
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var showFullPhoto: Data? = nil
    @State private var showShareSheet = false
    @State private var shareImage: UIImage? = nil
    @State private var showPackageConsumePrompt = false
    @State private var packageConsumeMessage = ""
    @AppStorage("studioName") private var studioName = "我的工作室"

    private var matchedCustomer: Customer? {
        customer(for: appointment, in: customers)
    }

    private var latestCustomerNote: String? {
        allAppointments
            .filter { $0.id != appointment.id && normalizedLookupKey($0.customerName) == normalizedLookupKey(appointment.customerName) }
            .sorted { $0.startTime > $1.startTime }
            .compactMap { item in
                let trimmed = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? nil : trimmed
            }
            .first
    }

    private var conflictingAppointment: Appointment? {
        return ConflictDetectionService.findConflictingAppointment(
            for: appointment,
            in: allAppointments,
            proposedStart: appointment.startTime,
            proposedEnd: appointment.endTime
        )
    }

    private var outstandingAmount: Double {
        max(appointment.price - appointment.deposit, 0)
    }

    private var activePackage: ServicePackage? {
        firstActivePackage(for: appointment, packages: packages)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(appointment.startTime.formattedTimeRange(to: appointment.endTime))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.pbAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.pbAccentSoft)
                        .clipShape(Capsule())
                    Text(appointment.serviceName)
                        .font(.system(size: 30, weight: .black, design: .rounded))
                    Text(appointment.startTime.shortMonthDayText)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(Color.pbSubtext)
                }

                VStack(alignment: .leading, spacing: 14) {
                    DetailRow(title: "客户", value: appointment.customerName)
                    DetailRow(title: "金额", value: appointment.price.yuanText, valueColor: .pbAccent)
                    if appointment.deposit > 0 {
                        DetailRow(title: "定金", value: appointment.deposit.yuanText, valueColor: .pbGold)
                        DetailRow(
                            title: "待收",
                            value: max(0, appointment.price - appointment.deposit).yuanText,
                            valueColor: .pbSuccess
                        )
                    }
                    Divider()
                    HStack {
                        Text("支付方式")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.pbSubtext)
                        Spacer()
                        HStack(spacing: 6) {
                            Image(systemName: appointment.paymentMethod.icon)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(appointment.paymentMethod.color)
                            Text(appointment.paymentMethod.rawValue)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(appointment.paymentMethod.color)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(appointment.paymentMethod.color.opacity(0.10))
                        .clipShape(Capsule())
                    }
                    DetailRow(title: "状态", value: appointment.status.title, valueColor: appointment.status.color)
                }
                .padding(22)
                .background(Color.pbCard)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                if let activePackage {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("可用次卡")
                            .font(.system(size: 17, weight: .bold))
                        DetailHintRow(
                            icon: "ticket.fill",
                            title: activePackage.serviceName,
                            value: "剩余 \(activePackage.remainingCount) 次"
                        )
                    }
                    .padding(22)
                    .background(Color.pbGoldSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                if let matchedCustomer,
                   matchedCustomer.preferenceSummary != nil || latestCustomerNote != nil {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("客户提示")
                            .font(.system(size: 17, weight: .bold))

                        if let preferenceSummary = matchedCustomer.preferenceSummary {
                            DetailHintRow(icon: "heart.text.square.fill", title: "长期偏好", value: preferenceSummary)
                        }
                        if let latestCustomerNote {
                            DetailHintRow(icon: "clock.arrow.circlepath", title: "最近备注", value: latestCustomerNote)
                        }
                    }
                    .padding(22)
                    .background(Color.pbAccentSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 16) {
                    DatePicker("开始时间", selection: $appointment.startTime, displayedComponents: [.date, .hourAndMinute])
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                    DatePicker("结束时间", selection: $appointment.endTime, in: appointment.startTime..., displayedComponents: [.date, .hourAndMinute])
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                    if !technicians.filter(\.isActive).isEmpty {
                        Picker("负责人员", selection: Binding(
                            get: { appointment.technicianID },
                            set: { newValue in
                                appointment.technicianID = newValue
                                appointment.technicianName = technicians.first { $0.id == newValue }?.name ?? ""
                            }
                        )) {
                            Text("任意").tag(UUID?.none)
                            ForEach(technicians.filter(\.isActive)) { tech in
                                Text(tech.name).tag(UUID?.some(tech.id))
                            }
                        }
                    }
                    HStack {
                        Text("金额")
                        Spacer()
                        TextField("0", value: $appointment.price, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 120)
                    }
                    HStack {
                        Text("定金")
                        Spacer()
                        TextField("0", value: $appointment.deposit, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 120)
                    }
                    if outstandingAmount > 0 {
                        Button {
                            appointment.deposit = appointment.price
                            try? modelContext.save()
                        } label: {
                            HStack {
                                Text("一键标记已结清")
                                Spacer()
                                Text(outstandingAmount.yuanText)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color.pbSuccess)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    Divider()
                    VStack(alignment: .leading, spacing: 10) {
                        Text("支付方式")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.pbSubtext)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(PaymentMethod.allCases) { method in
                                    Button {
                                        appointment.paymentMethod = method
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: method.icon)
                                                .font(.system(size: 12, weight: .bold))
                                            Text(method.rawValue)
                                                .font(.system(size: 13, weight: .bold))
                                        }
                                        .foregroundStyle(appointment.paymentMethod == method ? .white : Color.pbText)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(appointment.paymentMethod == method ? method.color : Color.pbBackground)
                                        .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        .scrollClipDisabled()
                    }
                }
                .padding(22)
                .background(Color.pbCard)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                // Photos section
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("作品照片")
                            .font(.system(size: 17, weight: .bold))
                        Spacer()
                        PhotosPicker(selection: $selectedPhotoItems, maxSelectionCount: 9, matching: .images) {
                            Label("添加", systemImage: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color.pbAccent)
                        }
                    }

                    if appointment.photos.isEmpty {
                        HStack(spacing: 12) {
                            PhotosPicker(selection: $selectedPhotoItems, maxSelectionCount: 9, matching: .images) {
                                VStack(spacing: 8) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 24, weight: .medium))
                                        .foregroundStyle(Color.pbMuted)
                                    Text("拍照或选图")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Color.pbSubtext)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 90)
                                .background(Color.pbBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(appointment.photos.sorted { $0.createdAt < $1.createdAt }, id: \.id) { photo in
                                    if let uiImage = UIImage(data: photo.imageData) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 100, height: 100)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .onTapGesture { showFullPhoto = photo.imageData }
                                            .contextMenu {
                                                Button(role: .destructive) {
                                                    modelContext.delete(photo)
                                                    try? modelContext.save()
                                                } label: {
                                                    Label("删除照片", systemImage: "trash")
                                                }
                                            }
                                    }
                                }
                            }
                            .padding(.horizontal, 2)
                        }
                        .scrollClipDisabled()
                    }
                }
                .padding(22)
                .background(Color.pbCard)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onChange(of: selectedPhotoItems) { _, items in
                    Task {
                        for item in items {
                            if let data = try? await item.loadTransferable(type: Data.self) {
                                let photo = AppointmentPhoto(imageData: data)
                                appointment.photos.append(photo)
                            }
                        }
                        selectedPhotoItems = []
                        try? modelContext.save()
                    }
                }
                .sheet(item: Binding(
                    get: { showFullPhoto.map { IdentifiableData(data: $0) } },
                    set: { showFullPhoto = $0?.data }
                )) { identifiable in
                    if let uiImage = UIImage(data: identifiable.data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .ignoresSafeArea()
                            .background(Color.black)
                    }
                }

                VStack(alignment: .leading, spacing: 16) {
                    Text("备注")
                        .font(.system(size: 17, weight: .bold))
                    TextField("点击添加备注，例如色号、过敏、定金", text: $appointment.note, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(14)
                        .background(Color.pbBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(22)
                .background(Color.pbCard)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(spacing: 12) {
                    ForEach(AppointmentStatus.allCases) { status in
                        Button {
                            setStatus(status)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: status == appointment.status ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(status.color)
                                Text("标记为\(status.title)")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(Color.pbText)
                                Spacer()
                            }
                            .padding(18)
                            .background(status == appointment.status ? Color.pbAccentSoft.opacity(0.5) : Color.pbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }

                // Share card button
                Button {
                    shareImage = makeShareCard()
                    showShareSheet = shareImage != nil
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 17, weight: .bold))
                        Text("分享预约确认单")
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundStyle(Color.pbAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.pbAccentSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Text("删除该预约")
                        .font(.system(size: 18, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(20)
        }
        .background(AppBackdrop().ignoresSafeArea())
        .navigationTitle("预约详情")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            previousStartTime = appointment.startTime
            previousEndTime = appointment.endTime
            _ = syncAppointmentTechnician(appointment, technicians: technicians)
        }
        .onChange(of: appointment.startTime) { _, _ in
            validateScheduleChange()
        }
        .onChange(of: appointment.endTime) { _, _ in
            validateScheduleChange()
        }
        .onDisappear {
            if let matchedCustomer {
                _ = syncCustomerSummary(matchedCustomer, appointments: allAppointments)
            }
            try? modelContext.save()
        }
        .sheet(isPresented: $showShareSheet) {
            if let img = shareImage {
                ShareSheet(items: [img])
            }
        }
        .confirmationDialog("确认删除该预约？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                let affectedCustomer = matchedCustomer
                modelContext.delete(appointment)
                if let affectedCustomer {
                    let remainingAppointments = allAppointments.filter { $0.id != appointment.id }
                    _ = syncCustomerSummary(affectedCustomer, appointments: remainingAppointments)
                }
                try? modelContext.save()
                dismiss()
            }
            Button("取消", role: .cancel) {}
        }
        .alert("这个时间已冲突", isPresented: $showConflictAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(conflictMessage)
        }
        .alert("次卡核销", isPresented: $showPackageConsumePrompt) {
            Button("核销 1 次") {
                _ = consumePackageIfPossible(for: appointment, packages: packages)
                try? modelContext.save()
            }
            Button("暂不处理", role: .cancel) {}
        } message: {
            Text(packageConsumeMessage)
        }
    }

    private func validateScheduleChange() {
        guard !isRestoringSchedule else { return }

        guard let conflictingAppointment else {
            previousStartTime = appointment.startTime
            previousEndTime = appointment.endTime
            try? modelContext.save()
            return
        }

        isRestoringSchedule = true
        appointment.startTime = previousStartTime
        appointment.endTime = previousEndTime
        isRestoringSchedule = false
        conflictMessage = buildConflictMessage(with: conflictingAppointment)
        showConflictAlert = true
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }

    private func buildConflictMessage(with conflictingAppointment: Appointment) -> String {
        return ConflictDetectionService.buildConflictMessage(
            for: appointment,
            conflicting: conflictingAppointment
        )
    }
    @MainActor
    private func makeShareCard() -> UIImage? {
        let card = AppointmentShareCard(studioName: studioName, appointment: appointment)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    private func setStatus(_ status: AppointmentStatus) {
        let previousStatus = appointment.status
        appointment.status = status
        if status == .completed && previousStatus != .completed, let activePackage {
            packageConsumeMessage = "客户当前有 \(activePackage.serviceName) 次卡，剩余 \(activePackage.remainingCount) 次。是否立即核销？"
            showPackageConsumePrompt = true
        }
        if let matchedCustomer {
            _ = syncCustomerSummary(matchedCustomer, appointments: allAppointments)
        }
        try? modelContext.save()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

private struct DetailRow: View {
    let title: String
    let value: String
    var valueColor: Color = .pbText

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color.pbSubtext)
            Spacer()
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(valueColor)
        }
    }
}

private struct DetailHintRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.pbAccent)
                .frame(width: 20, height: 20)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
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

private struct IdentifiableData: Identifiable {
    let id = UUID()
    let data: Data
}
