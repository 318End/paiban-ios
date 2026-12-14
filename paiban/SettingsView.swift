import PhotosUI
import SwiftData
import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AvatarStore.self) private var avatarStore
    @Query private var allAppointments: [Appointment]

    // Persisted settings
    @AppStorage("studioName") private var studioName = "我的工作室"
    @AppStorage("avatarInitial") private var avatarInitial = "美"
    @AppStorage("iCloudEnabled") private var iCloudEnabled = true
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 30
    @AppStorage("workStartHour") private var workStartHour = 9
    @AppStorage("workEndHour") private var workEndHour = 20
    @AppStorage("appLockEnabled") private var appLockEnabled = false
    @AppStorage("studioPhone") private var studioPhone = ""
    @AppStorage("studioCategory") private var studioCategory = "美甲"
    @AppStorage("studioAddress") private var studioAddress = ""
    @AppStorage("studioBio") private var studioBio = ""

    // Sheet / alert states
    @State private var showProfileEdit = false
    @State private var showWorkHoursEdit = false
    @State private var showExportShare = false
    @State private var exportText = ""
    @State private var showAbout = false
    @State private var showClearConfirm = false

    private var iCloudStatusText: String {
        iCloudEnabled ? "已开启，重启后生效" : "仅本机存储"
    }

    private var reminderSyncSignature: [String] {
        allAppointments.map {
            "\($0.id.uuidString)-\($0.startTime.timeIntervalSinceReferenceDate)-\($0.endTime.timeIntervalSinceReferenceDate)-\($0.statusRawValue)"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    Text("设置")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .padding(.top, 10)

                    // MARK: Profile Card
                    Button { showProfileEdit = true } label: {
                        HStack(spacing: 18) {
                            ZStack(alignment: .bottomTrailing) {
                                AvatarCircle(
                                    text: String(avatarInitial.prefix(1)),
                                    size: 66,
                                    tint: .pbAccent,
                                    imageData: avatarStore.photoData,
                                    useGradient: avatarStore.photoData == nil
                                )
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 22, height: 22)
                                    .background(Color.pbAccent2)
                                    .clipShape(Circle())
                                    .offset(x: 2, y: 2)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 8) {
                                    Text(studioName)
                                        .font(.system(size: 22, weight: .black, design: .rounded))
                                        .foregroundStyle(Color.pbText)
                                        .lineLimit(1)
                                    Text(studioCategory)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(Color.pbAccent)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.pbAccentSoft)
                                        .clipShape(Capsule())
                                }
                                if !studioBio.isEmpty {
                                    Text(studioBio)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Color.pbSubtext)
                                        .lineLimit(1)
                                } else {
                                    Text("点击完善工作室资料")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Color.pbSubtext)
                                }
                                if !studioPhone.isEmpty {
                                    HStack(spacing: 4) {
                                        Image(systemName: "phone.fill")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(Color.pbMuted)
                                        Text(studioPhone)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Color.pbMuted)
                                    }
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Color.pbLine)
                        }
                        .padding(22)
                        .background(Color.pbCard)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.pbLine.opacity(0.85), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.045), radius: 20, y: 8)
                    }
                    .buttonStyle(.plain)

                    // MARK: 服务与技师
                    SectionLabel(text: "服务与人员")
                    SettingsGroup {
                        NavigationLink {
                            ServiceManagementView()
                        } label: {
                            SettingsRow(icon: "scissors", tint: Color.pbAccentSoft, title: "服务项目管理")
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 74)
                        NavigationLink {
                            TechnicianManagementView()
                        } label: {
                            SettingsRow(icon: "person.2.fill", tint: Color.pbSageSoft, title: "人员管理")
                        }
                        .buttonStyle(.plain)
                    }

                    // MARK: 工作时间
                    SectionLabel(text: "工作时间")
                    SettingsGroup {
                        Button { showWorkHoursEdit = true } label: {
                            SettingsRow(
                                icon: "clock.fill",
                                tint: Color.pbStoneSoft,
                                title: "营业时间",
                                detail: "\(workStartHour):00 – \(workEndHour):00"
                            )
                        }
                        .buttonStyle(.plain)
                    }

    // MARK: 通知
                    SectionLabel(text: "通知")
                    SettingsGroup {
                        SettingsRow(
                            icon: "bell.fill",
                            tint: Color.pbGoldSoft,
                            title: "预约提醒",
                            trailing: AnyView(
                                Toggle("", isOn: $reminderEnabled)
                                    .labelsHidden()
                                    .tint(Color.pbAccent)
                                    .onChange(of: reminderEnabled) { _, on in
                                        if on { requestNotificationPermission() }
                                    }
                            )
                        )
                        if reminderEnabled {
                            Divider().padding(.leading, 74)
                            SettingsRow(
                                icon: "timer",
                                tint: Color.pbGoldSoft,
                                title: "提前提醒",
                                trailing: AnyView(
                                    Picker("", selection: $reminderMinutes) {
                                        Text("15分钟").tag(15)
                                        Text("30分钟").tag(30)
                                        Text("1小时").tag(60)
                                    }
                                    .labelsHidden()
                                    .tint(Color.pbAccent)
                                )
                            )
                        }
                    }

                    // MARK: 隐私与安全
                    SectionLabel(text: "隐私与安全")
                    SettingsGroup {
                        SettingsRow(
                            icon: "faceid",
                            tint: Color.pbAccentSoft,
                            title: "Face ID / Touch ID 锁定",
                            trailing: AnyView(
                                Toggle("", isOn: $appLockEnabled)
                                    .labelsHidden()
                                    .tint(Color.pbAccent)
                            )
                        )
                    }

                    // MARK: 数据与同步
                    SectionLabel(text: "数据与同步")
                    SettingsGroup {
                        SettingsRow(
                            icon: "icloud.and.arrow.up.fill",
                            tint: Color.pbInfoSoft,
                            title: "iCloud 同步",
                            detail: iCloudStatusText,
                            trailing: AnyView(
                                Toggle("", isOn: $iCloudEnabled)
                                    .labelsHidden()
                                    .tint(Color.pbAccent)
                            )
                        )
                        Divider().padding(.leading, 74)
                        Button {
                            exportText = makeCSV()
                            showExportShare = true
                        } label: {
                            SettingsRow(icon: "doc.text.fill", tint: Color.pbSageSoft, title: "导出账单 CSV")
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 74)
                        Button(role: .destructive) { showClearConfirm = true } label: {
                            HStack(spacing: 18) {
                                Image(systemName: "trash.fill")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(Color.red)
                                    .frame(width: 42, height: 42)
                                    .background(Color.red.opacity(0.10))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                Text("清除全部数据")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(Color.red)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(Color.pbLine)
                            }
                            .padding(.horizontal, 20)
                            .frame(height: 72)
                        }
                    }
                    Text("iCloud 开关会在下次启动时应用到本地数据容器。")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.pbSubtext)
                        .padding(.horizontal, 6)

                    // MARK: 关于
                    SectionLabel(text: "关于")
                    SettingsGroup {
                        SettingsRow(icon: "star.fill", tint: Color.pbGoldSoft, title: "给个好评")
                        Divider().padding(.leading, 74)
                        SettingsRow(icon: "envelope.fill", tint: Color.pbInfoSoft, title: "意见反馈")
                        Divider().padding(.leading, 74)
                        Button { showAbout = true } label: {
                            SettingsRow(icon: "info.circle.fill", tint: Color.pbStoneSoft, title: "关于软件", detail: "v1.0.0")
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 108)
            }
            .background(AppBackdrop().ignoresSafeArea())
            .onAppear {
                AppointmentReminderScheduler.sync(
                    appointments: allAppointments,
                    enabled: reminderEnabled,
                    reminderMinutes: reminderMinutes
                )
            }
            .onChange(of: reminderSyncSignature) { _, _ in
                AppointmentReminderScheduler.sync(
                    appointments: allAppointments,
                    enabled: reminderEnabled,
                    reminderMinutes: reminderMinutes
                )
            }
            .onChange(of: reminderEnabled) { _, isEnabled in
                AppointmentReminderScheduler.sync(
                    appointments: allAppointments,
                    enabled: isEnabled,
                    reminderMinutes: reminderMinutes
                )
            }
            .onChange(of: reminderMinutes) { _, minutes in
                AppointmentReminderScheduler.sync(
                    appointments: allAppointments,
                    enabled: reminderEnabled,
                    reminderMinutes: minutes
                )
            }
            // Sheets
            .sheet(isPresented: $showProfileEdit) {
                    ProfileEditSheet(
                        studioName: $studioName,
                        avatarInitial: $avatarInitial,
                        studioPhone: $studioPhone,
                        studioCategory: $studioCategory,
                        studioAddress: $studioAddress,
                        studioBio: $studioBio
                    )
            }
            .sheet(isPresented: $showWorkHoursEdit) {
                WorkHoursSheet(startHour: $workStartHour, endHour: $workEndHour)
            }
            .sheet(isPresented: $showExportShare) {
                ShareSheet(items: [exportText])
            }
            .alert("关于排班记账", isPresented: $showAbout) {
                Button("好", role: .cancel) {}
            } message: {
                Text("版本 1.0.0\n为独立美业工作者打造。\n全部数据存储在本机，支持 iCloud 备份。")
            }
            .confirmationDialog("确认清除全部数据？此操作不可撤销。", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清除全部数据", role: .destructive) { clearAllData() }
                Button("取消", role: .cancel) {}
            }
        }
    }

    // MARK: - Helpers

    private func makeCSV() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        var lines = ["日期,客户,项目,人员,金额,状态,备注"]
        for item in allAppointments.sorted(by: { $0.startTime > $1.startTime }) {
            let row = [
                formatter.string(from: item.startTime),
                item.customerName,
                item.serviceName,
                item.technicianName,
                String(format: "%.2f", item.price),
                item.status.title,
                item.note.replacingOccurrences(of: ",", with: "，")
            ].joined(separator: ",")
            lines.append(row)
        }
        return lines.joined(separator: "\n")
    }

    private func clearAllData() {
        try? modelContext.delete(model: Appointment.self)
        try? modelContext.delete(model: AppointmentPhoto.self)
        try? modelContext.delete(model: ServicePackage.self)
        try? modelContext.delete(model: Customer.self)
        try? modelContext.delete(model: Expense.self)
        try? modelContext.delete(model: ServiceItem.self)
        try? modelContext.delete(model: Technician.self)
        try? modelContext.delete(model: AppointmentTemplate.self)
        try? modelContext.save()
        AppointmentReminderScheduler.removeAll()
        avatarStore.clearPhoto()
        studioName = "我的工作室"
        avatarInitial = "美"
        iCloudEnabled = true
        reminderEnabled = false
        reminderMinutes = 30
        workStartHour = 9
        workEndHour = 20
        appLockEnabled = false
        studioPhone = ""
        studioCategory = "美甲"
        studioAddress = ""
        studioBio = ""
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }
}

// MARK: - Profile Edit Sheet

private struct ProfileEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AvatarStore.self) private var avatarStore
    @Binding var studioName: String
    @Binding var avatarInitial: String
    @Binding var studioPhone: String
    @Binding var studioCategory: String
    @Binding var studioAddress: String
    @Binding var studioBio: String

    private let categories = ["美甲", "美睫", "美发", "纹绣", "宠物美容", "美容", "按摩", "其他"]

    @State private var draftName = ""
    @State private var draftInitial = ""
    @State private var draftPhone = ""
    @State private var draftCategory = ""
    @State private var draftAddress = ""
    @State private var draftBio = ""
    @State private var draftPhotoData: Data?
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackdrop().ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        // Avatar
                        HStack {
                            Spacer()
                            VStack(spacing: 14) {
                                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                    ZStack(alignment: .bottomTrailing) {
                                        AvatarCircle(
                                            text: draftInitial.isEmpty ? "美" : draftInitial,
                                            size: 108,
                                            tint: .pbAccent,
                                            imageData: draftPhotoData,
                                            useGradient: draftPhotoData == nil
                                        )
                                        ZStack {
                                            Circle().fill(Color.pbAccent)
                                            Image(systemName: "camera.fill")
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                        .frame(width: 32, height: 32)
                                        .offset(x: 4, y: 4)
                                    }
                                }
                                if draftPhotoData != nil {
                                    Button(role: .destructive) {
                                        draftPhotoData = nil
                                    } label: {
                                        Label("移除头像", systemImage: "trash")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(.red.opacity(0.8))
                                    }
                                }
                            }
                            Spacer()
                        }
                        .padding(.top, 8)

                        // Studio name
                        ProfileFieldBlock(label: "工作室 / 店铺名称") {
                            TextField("例如：Mila Studio", text: $draftName)
                                .font(.system(size: 17, weight: .semibold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .background(Color.pbCard)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        // Category
                        ProfileFieldBlock(label: "经营类目") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(categories, id: \.self) { cat in
                                        Button { draftCategory = cat } label: {
                                            Text(cat)
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundStyle(draftCategory == cat ? .white : Color.pbText)
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 10)
                                                .background(draftCategory == cat ? Color.pbAccent : Color.pbCard)
                                                .overlay(
                                                    Capsule().stroke(Color.pbLine.opacity(draftCategory == cat ? 0 : 0.9), lineWidth: 1)
                                                )
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                                .padding(.horizontal, 2)
                            }
                            .scrollClipDisabled()
                        }

                        // Phone
                        ProfileFieldBlock(label: "联系电话（选填）") {
                            HStack(spacing: 12) {
                                Image(systemName: "phone.fill")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Color.pbSubtext)
                                TextField("139 0000 0000", text: $draftPhone)
                                    .keyboardType(.phonePad)
                                    .font(.system(size: 17, weight: .semibold))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(Color.pbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        // Address
                        ProfileFieldBlock(label: "地址（选填）") {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "location.fill")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Color.pbSubtext)
                                    .padding(.top, 2)
                                TextField("例如：北京市朝阳区 xxx 号", text: $draftAddress, axis: .vertical)
                                    .lineLimit(2...3)
                                    .font(.system(size: 17, weight: .semibold))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(Color.pbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        // Bio
                        ProfileFieldBlock(label: "简介（选填）") {
                            TextField("用一句话介绍你的工作室，例如：专注韩式美甲 8 年", text: $draftBio, axis: .vertical)
                                .lineLimit(2...4)
                                .font(.system(size: 15, weight: .medium))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .background(Color.pbCard)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        // Avatar initial
                        ProfileFieldBlock(label: "头像首字（未设置照片时显示）") {
                            TextField("单个汉字或字母", text: $draftInitial)
                                .font(.system(size: 17, weight: .semibold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .background(Color.pbCard)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .onChange(of: draftInitial) { _, v in
                                    if v.count > 1 { draftInitial = String(v.prefix(1)) }
                                }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("我的工作室")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(Color.pbSubtext)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.pbAccent)
                }
            }
            .onAppear {
                draftName = studioName
                draftInitial = avatarInitial
                draftPhone = studioPhone
                draftCategory = studioCategory
                draftAddress = studioAddress
                draftBio = studioBio
                draftPhotoData = avatarStore.photoData
            }
            .onChange(of: selectedPhoto) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        draftPhotoData = img.jpegData(compressionQuality: 0.7)
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(28)
    }

    private func save() {
        let name = draftName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty { studioName = name }
        if !draftInitial.isEmpty { avatarInitial = draftInitial }
        studioPhone = draftPhone.trimmingCharacters(in: .whitespaces)
        studioCategory = draftCategory.isEmpty ? "美甲" : draftCategory
        studioAddress = draftAddress.trimmingCharacters(in: .whitespaces)
        studioBio = draftBio.trimmingCharacters(in: .whitespaces)
        avatarStore.setPhoto(draftPhotoData)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dismiss()
    }
}

private struct ProfileFieldBlock<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.pbSubtext)
                .textCase(.uppercase)
                .tracking(0.4)
            content
        }
    }
}

// MARK: - Work Hours Sheet

private struct WorkHoursSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var startHour: Int
    @Binding var endHour: Int

    var body: some View {
        NavigationStack {
            Form {
                Section("营业开始") {
                    Picker("开始时间", selection: $startHour) {
                        ForEach(6..<12) { h in Text("\(h):00").tag(h) }
                    }
                    .pickerStyle(.wheel)
                }
                Section("营业结束") {
                    Picker("结束时间", selection: $endHour) {
                        ForEach(18..<25) { h in Text("\(h == 24 ? 0 : h):00").tag(h) }
                    }
                    .pickerStyle(.wheel)
                }
            }
            .navigationTitle("营业时间")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(Color.pbAccent)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationCornerRadius(28)
    }
}

// MARK: - Shared Components

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

private struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(Color.pbSubtext)
            .textCase(.uppercase)
            .padding(.horizontal, 4)
            .padding(.bottom, -16)
    }
}

private struct SettingsGroup<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .background(Color.pbCard)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.pbLine.opacity(0.85), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.03), radius: 12, x: 0, y: 5)
    }
}

private struct SettingsRow: View {
    let icon: String
    let tint: Color
    let title: String
    var detail: String = ""
    var trailing: AnyView? = nil

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Color.pbAccent)
                .frame(width: 42, height: 42)
                .background(tint)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.pbText)
            Spacer()
            if let trailing {
                trailing
            } else {
                if !detail.isEmpty {
                    Text(detail)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.pbSubtext)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.pbLine)
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 68)
    }
}
