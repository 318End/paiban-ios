import SwiftData
import SwiftUI
import UIKit

struct QuickAddSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Customer.lastVisit, order: .reverse) private var customers: [Customer]
    @Query(sort: \Appointment.startTime) private var appointments: [Appointment]
    @Query(sort: \ServiceItem.name) private var services: [ServiceItem]
    @Query(sort: \Technician.sortOrder) private var technicians: [Technician]
    @Query(sort: \AppointmentTemplate.createdAt, order: .reverse) private var templates: [AppointmentTemplate]

    @State private var searchText = ""
    @State private var selectedCustomerID: UUID?
    @State private var selectedServiceID: UUID?
    @State private var selectedCategory = "全部"
    @State private var selectedTechnicianID: UUID?
    @State private var startTime = Date()
    @State private var note = ""
    @State private var paymentMethod: PaymentMethod = .wechat
    @State private var depositText = ""
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var showAlert = false
    private let initialStartTime: Date?

    init(initialStartTime: Date? = nil) {
        self.initialStartTime = initialStartTime
    }

    private var selectedCustomer: Customer? {
        customers.first { $0.id == selectedCustomerID }
    }

    private var filteredCustomers: [Customer] {
        guard !searchText.isEmpty else { return customers }
        return customers.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) || $0.phone.contains(searchText)
        }
    }

    private var selectedService: ServiceItem? {
        services.first { $0.id == selectedServiceID }
    }

    private var typedCustomerName: String {
        canonicalCustomerName(searchText)
    }

    private var selectedTechnicianName: String {
        technicians.first { $0.id == selectedTechnicianID }?.name ?? ""
    }

    private var selectedTechnician: Technician? {
        technicians.first { $0.id == selectedTechnicianID }
    }

    private var draftEndTime: Date {
        guard let selectedService else { return startTime }
        return Calendar.current.date(byAdding: .minute, value: selectedService.defaultDuration, to: startTime) ?? startTime
    }

    private var categories: [String] {
        ["全部"] + Array(Set(services.map(\.category))).sorted()
    }

    private var filteredServices: [ServiceItem] {
        services.filter { service in
            (selectedCategory == "全部" || service.category == selectedCategory) &&
            (searchText.isEmpty || service.name.localizedCaseInsensitiveContains(searchText))
        }
    }

    private var total: Double {
        selectedService?.defaultPrice ?? 0
    }

    private var visibleTemplates: [AppointmentTemplate] {
        Array(templates.filter { $0.isPinned }.prefix(6))
    }

    private var selectedCustomerHistory: [Appointment] {
        guard let selectedCustomer else { return [] }
        return appointments
            .filter { appointmentBelongs($0, to: selectedCustomer) }
            .sorted { $0.startTime > $1.startTime }
    }

    private var recentServiceName: String? {
        selectedCustomerHistory.first?.serviceName
    }

    private var recentCustomerNote: String? {
        selectedCustomerHistory
            .compactMap { appointment in
                let trimmed = appointment.note.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? nil : trimmed
            }
            .first
    }

    private var scheduleConflict: Appointment? {
        guard selectedService != nil else { return nil }
        let customerName = selectedCustomer?.name ?? typedCustomerName
        return firstConflict(customerName: customerName, technicianName: selectedTechnicianName, startTime: startTime, endTime: draftEndTime)
    }

    private var scheduleConflictMessage: String? {
        guard let scheduleConflict else { return nil }
        let customerName = selectedCustomer?.name ?? typedCustomerName
        return conflictMessage(for: scheduleConflict, customerName: customerName, technicianName: selectedTechnicianName)
    }

    var body: some View {
        ZStack {
            AppBackdrop().ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    Capsule()
                        .fill(Color.pbLine)
                        .frame(width: 56, height: 6)
                        .padding(.top, 10)
                        .frame(maxWidth: .infinity)

                    HStack {
                        Text("快速记单")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                        Spacer()
                        Button(action: { dismiss() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(Color.pbText)
                                .frame(width: 44, height: 44)
                                .background(Color.pbCard)
                                .overlay(Circle().stroke(Color.white.opacity(0.82), lineWidth: 1.4))
                                .clipShape(Circle())
                        }
                    }

                    HStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Color.pbSubtext)
                        TextField("搜索客户或服务", text: $searchText)
                            .textInputAutocapitalization(.never)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 56)
                    .background(Color.pbCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.pbLine.opacity(0.9), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    VStack(alignment: .leading, spacing: 14) {
                        Text("常用客户")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.pbText)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(filteredCustomers.prefix(8)) { customer in
                                    CustomerChip(customer: customer, isSelected: customer.id == selectedCustomerID) {
                                        selectedCustomerID = customer.id
                                        impact()
                                    }
                                }
                                Button(action: createNewCustomer) {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            Circle().stroke(Color.pbLine, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                            Image(systemName: "plus")
                                                .font(.system(size: 22, weight: .bold))
                                                .foregroundStyle(Color.pbSubtext)
                                        }
                                        .frame(width: 60, height: 60)
                                        Text("新建")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(Color.pbText)
                                    }
                                }
                            }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                        }
                            .scrollClipDisabled()

                        if let selectedCustomer,
                           selectedCustomer.preferenceSummary != nil || recentServiceName != nil || recentCustomerNote != nil {
                            QuickAddCustomerInsightCard(
                                customer: selectedCustomer,
                                recentServiceName: recentServiceName,
                                recentNote: recentCustomerNote
                            )
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("常用模板")
                                    .font(.system(size: 16, weight: .bold))
                                Spacer()
                                Button("保存当前组合", action: saveTemplate)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color.pbAccent)
                            }

                            if !visibleTemplates.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(visibleTemplates) { template in
                                            Button {
                                                applyTemplate(template)
                                            } label: {
                                                VStack(alignment: .leading, spacing: 6) {
                                                    Text(template.name)
                                                        .font(.system(size: 14, weight: .bold))
                                                        .foregroundStyle(Color.pbText)
                                                        .lineLimit(1)
                                                    Text(template.serviceName)
                                                        .font(.system(size: 12, weight: .medium))
                                                        .foregroundStyle(Color.pbSubtext)
                                                        .lineLimit(1)
                                                    if !template.technicianName.isEmpty {
                                                        Text(template.technicianName)
                                                            .font(.system(size: 11, weight: .semibold))
                                                            .foregroundStyle(Color.pbAccent)
                                                    }
                                                }
                                                .frame(width: 132, alignment: .leading)
                                                .padding(12)
                                                .background(Color.pbCard)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .stroke(Color.pbLine.opacity(0.9), lineWidth: 1)
                                                )
                                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                            .contextMenu {
                                                Button(role: .destructive) {
                                                    modelContext.delete(template)
                                                    try? modelContext.save()
                                                } label: {
                                                    Label("删除模板", systemImage: "trash")
                                                }
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 2)
                                }
                                .scrollClipDisabled()
                            } else {
                                Text("把常记的服务和人员存成模板，下次一键带出。")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Color.pbSubtext)
                            }
                        }

                        HStack {
                            Text("服务项目")
                                .font(.system(size: 16, weight: .bold))
                            Spacer()
                            Text(selectedCategory)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Color.pbAccent)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(categories, id: \.self) { category in
                                    Button(action: { selectedCategory = category }) {
                                        Text(category)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundStyle(selectedCategory == category ? .white : Color.pbText)
                                            .padding(.horizontal, 18)
                                            .padding(.vertical, 11)
                                            .background(selectedCategory == category ? Color.pbAccent : Color.pbCard)
                                            .overlay(
                                                Capsule().stroke(Color.pbLine.opacity(selectedCategory == category ? 0 : 0.9), lineWidth: 1)
                                            )
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                            .padding(.horizontal, 4)
                        }
                        .scrollClipDisabled()

                        VStack(spacing: 12) {
                            ForEach(filteredServices) { service in
                                ServiceChoiceRow(service: service, isSelected: service.id == selectedServiceID) {
                                    selectedServiceID = service.id
                                    impact()
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        DatePicker("预约时间", selection: $startTime, displayedComponents: [.date, .hourAndMinute])
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                            .font(.system(size: 16, weight: .semibold))

                        if !technicians.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("负责人员")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Color.pbText)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        Button {
                                            selectedTechnicianID = nil
                                        } label: {
                                            Text("任意")
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundStyle(selectedTechnicianID == nil ? .white : Color.pbText)
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 10)
                                                .background(selectedTechnicianID == nil ? Color.pbAccent : Color.pbCard)
                                                .overlay(
                                                    Capsule().stroke(Color.pbLine.opacity(selectedTechnicianID == nil ? 0 : 0.9), lineWidth: 1)
                                                )
                                                .clipShape(Capsule())
                                        }
                                        ForEach(technicians.filter(\.isActive)) { tech in
                                            Button {
                                                selectedTechnicianID = tech.id
                                            } label: {
                                                HStack(spacing: 6) {
                                                    AvatarCircle(text: tech.name, size: 22, tint: selectedTechnicianID == tech.id ? .pbAccent : .pbMuted)
                                                    Text(tech.name)
                                                        .font(.system(size: 15, weight: .bold))
                                                        .foregroundStyle(selectedTechnicianID == tech.id ? .white : Color.pbText)
                                                }
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 10)
                                                .background(selectedTechnicianID == tech.id ? Color.pbAccent : Color.pbCard)
                                                .overlay(
                                                    Capsule().stroke(Color.pbLine.opacity(selectedTechnicianID == tech.id ? 0 : 0.9), lineWidth: 1)
                                                )
                                                .clipShape(Capsule())
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 4)
                                }
                                .scrollClipDisabled()
                            }
                        }

                        TextField("备注，例如色号、过敏", text: $note, axis: .vertical)
                            .lineLimit(2...4)
                            .padding(14)
                            .background(Color.pbCard)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Color.pbLine.opacity(0.9), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        // Payment method
                        VStack(alignment: .leading, spacing: 10) {
                            Text("支付方式")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Color.pbText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(PaymentMethod.allCases) { method in
                                        Button {
                                            paymentMethod = method
                                            impact()
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: method.icon)
                                                    .font(.system(size: 13, weight: .bold))
                                                Text(method.rawValue)
                                                    .font(.system(size: 14, weight: .bold))
                                                    .lineLimit(1)
                                                    .fixedSize()
                                            }
                                            .foregroundStyle(paymentMethod == method ? .white : Color.pbText)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 9)
                                            .background(paymentMethod == method ? method.color : Color.pbCard)
                                            .overlay(
                                                Capsule().stroke(Color.pbLine.opacity(paymentMethod == method ? 0 : 0.9), lineWidth: 1)
                                            )
                                            .clipShape(Capsule())
                                        }
                                    }
                                }
                                .padding(.horizontal, 2)
                            }
                            .scrollClipDisabled()
                        }

                        // Deposit
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("定金（选填）")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color.pbSubtext)
                                HStack(spacing: 6) {
                                    Text("¥")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(Color.pbSubtext)
                                    TextField("0", text: $depositText)
                                        .keyboardType(.decimalPad)
                                        .font(.system(size: 18, weight: .bold, design: .rounded))
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity)
                            .background(Color.pbCard)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Color.pbLine.opacity(0.9), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        if let scheduleConflictMessage {
                            ConflictHintCard(message: scheduleConflictMessage)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 24)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                actionBar
            }
        }
        .onAppear {
            if let initialStartTime {
                startTime = initialStartTime
            }
            selectedCustomerID = selectedCustomerID ?? customers.first?.id
            selectedServiceID = selectedServiceID ?? services.first?.id
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private var actionBar: some View {
        VStack(spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text("合计")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.pbSubtext)
                Spacer()
                Text(total.yuanText)
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(Color.pbAccent)
            }

            Button(action: saveAppointment) {
                Label("确认记单", systemImage: "arrow.right")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(
                        canSave
                            ? LinearGradient(colors: [Color.pbAccent, Color.pbAccent2], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [Color.pbMuted.opacity(0.50), Color.pbMuted.opacity(0.50)], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .disabled(!canSave)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 20)
        .background(Color.pbCard)
            .compositingGroup()
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.pbLine.opacity(0.9))
                .frame(height: 1)
        }
        .shadow(color: .black.opacity(0.08), radius: 18, x: 0, y: -4)
    }

    private var canSave: Bool {
        selectedService != nil && (selectedCustomer != nil || !typedCustomerName.isEmpty) && scheduleConflict == nil
    }

    private func createNewCustomer() {
        guard !typedCustomerName.isEmpty else {
            presentAlert(title: "先输入客户姓名", message: "在顶部输入客户姓名后，再创建新的客户档案。")
            return
        }

        if let existingCustomer = matchingCustomer(in: customers, name: typedCustomerName) {
            selectedCustomerID = existingCustomer.id
            presentAlert(title: "已关联现有客户", message: "客户“\(existingCustomer.name)”已经存在，已为你自动选中，避免重复创建。")
            impact(style: .medium)
            return
        }

        let customer = Customer(name: typedCustomerName, totalSpent: 0, lastVisit: .distantPast, tag: "新客")
        modelContext.insert(customer)
        selectedCustomerID = customer.id
        try? modelContext.save()
        impact()
    }

    private func saveAppointment() {
        guard let service = selectedService else { return }

        let customer: Customer
        if let selectedCustomer {
            customer = selectedCustomer
        } else if let existingCustomer = matchingCustomer(in: customers, name: typedCustomerName) {
            customer = existingCustomer
        } else {
            guard !typedCustomerName.isEmpty else {
                presentAlert(title: "请选择客户", message: "需要先选择现有客户，或者输入姓名后新建客户档案。")
                return
            }
            let newCustomer = Customer(name: typedCustomerName, lastVisit: .distantPast, tag: "新客")
            modelContext.insert(newCustomer)
            customer = newCustomer
        }

        let techName = selectedTechnicianName
        let endTime = draftEndTime
        if let conflict = firstConflict(customerName: customer.name, technicianName: techName, startTime: startTime, endTime: endTime) {
            presentAlert(title: "这个时间排不开", message: conflictMessage(for: conflict, customerName: customer.name, technicianName: techName))
            impact(style: .rigid)
            return
        }

        let appointment = Appointment(
            customerID: customer.id,
            customerName: customer.name,
            serviceName: service.name,
            price: service.defaultPrice,
            startTime: startTime,
            endTime: endTime,
            status: .pending,
            note: note,
            technicianID: selectedTechnician?.id,
            technicianName: techName,
            paymentMethod: paymentMethod,
            deposit: Double(depositText) ?? 0
        )

        modelContext.insert(appointment)
        _ = syncCustomerSummary(customer, appointments: appointments + [appointment])
        try? modelContext.save()
        impact()
        dismiss()
    }

    private func saveTemplate() {
        guard let service = selectedService else {
            presentAlert(title: "先选服务", message: "模板至少需要包含服务项目。")
            return
        }

        let technicianName = selectedTechnician?.name ?? ""
        let name = technicianName.isEmpty ? service.name : "\(service.name) · \(technicianName)"
        let template = AppointmentTemplate(
            name: name,
            serviceName: service.name,
            serviceCategory: service.category,
            price: service.defaultPrice,
            durationMinutes: service.defaultDuration,
            technicianID: selectedTechnician?.id,
            technicianName: technicianName,
            paymentMethod: paymentMethod,
            note: note
        )
        modelContext.insert(template)
        try? modelContext.save()
        impact(style: .medium)
    }

    private func applyTemplate(_ template: AppointmentTemplate) {
        if let service = services.first(where: { $0.name == template.serviceName }) {
            selectedServiceID = service.id
        }
        selectedTechnicianID = template.technicianID ?? technicians.first(where: { $0.name == template.technicianName })?.id
        paymentMethod = template.paymentMethod
        if !template.note.isEmpty {
            note = template.note
        }
        impact(style: .medium)
    }

    private func firstConflict(customerName: String, technicianName: String, startTime: Date, endTime: Date) -> Appointment? {
        return ConflictDetectionService.findConflictingAppointment(
            customerName: customerName,
            technicianName: technicianName,
            startTime: startTime,
            endTime: endTime,
            in: appointments
        )
    }

    private func conflictMessage(for appointment: Appointment, customerName: String, technicianName: String) -> String {
        return ConflictDetectionService.buildConflictMessage(
            for: appointment,
            customerName: customerName,
            technicianName: technicianName
        )
    }

    private func presentAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }

    private func impact(style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}

private struct QuickAddCustomerInsightCard: View {
    let customer: Customer
    let recentServiceName: String?
    let recentNote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.pbAccent)
                Text("客户提示")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.pbText)
            }

            VStack(alignment: .leading, spacing: 8) {
                if let preferenceSummary = customer.preferenceSummary {
                    QuickAddInsightLine(title: "偏好", value: preferenceSummary)
                }
                if let recentServiceName {
                    QuickAddInsightLine(title: "最近项目", value: recentServiceName)
                }
                if let recentNote {
                    QuickAddInsightLine(title: "最近备注", value: recentNote)
                }
            }
        }
        .padding(16)
        .background(Color.pbAccentSoft)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.pbLine.opacity(0.7), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct QuickAddInsightLine: View {
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.pbSubtext)
                .frame(width: 56, alignment: .leading)
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.pbText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

private struct ConflictHintCard: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.pbGold)
                .padding(.top, 2)

            Text(message)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.pbText)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.pbWarningSoft)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct CustomerChip: View {
    let customer: Customer
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                AvatarCircle(text: customer.name, size: 60, tint: isSelected ? .pbAccent : .pbSubtext, imageData: customer.photoData)
                    .overlay {
                        Circle().stroke(isSelected ? Color.pbAccent : Color.clear, lineWidth: 3)
                    }
                Text(customer.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.pbText)
                    .lineLimit(1)
            }
            .frame(width: 76)
            .padding(.vertical, 2)
        }
    }
}

private struct ServiceChoiceRow: View {
    let service: ServiceItem
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(isSelected ? Color.pbAccent : Color.pbLine)
                    .frame(width: 5, height: 42)
                VStack(alignment: .leading, spacing: 6) {
                    Text(service.name)
                        .font(.system(size: 19, weight: .black, design: .rounded))
                    Text("约 \(service.defaultDuration) 分钟")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.pbAccent)
                }
                Spacer()
                Text(service.defaultPrice.yuanText)
                    .font(.system(size: 24, weight: .black, design: .rounded))
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(isSelected ? Color.pbAccent : Color.pbLine)
            }
            .foregroundStyle(isSelected ? Color.pbText : Color.pbText.opacity(0.9))
            .padding(18)
            .background(isSelected ? Color.pbAccentSoft : Color.pbCard)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Color.pbAccent : Color.pbLine, lineWidth: 1.2)
            }
        }
    }
}
