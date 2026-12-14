import PhotosUI
import SwiftData
import SwiftUI

struct CustomerEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Customer.name) private var allCustomers: [Customer]
    @Query private var allAppointments: [Appointment]
    @Query private var allPackages: [ServicePackage]

    var customer: Customer?

    @State private var name = ""
    @State private var phone = ""
    @State private var tag = ""
    @State private var source: CustomerSource?
    @State private var preferenceNote = ""
    @State private var followUpDueDate: Date?
    @State private var lastFollowUpNote = ""
    @State private var photoData: Data?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var validationMessage = ""
    @State private var showValidationAlert = false

    private var isEditing: Bool { customer != nil }

    var body: some View {
        NavigationStack {
            Form {
                // Avatar section
                Section {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                AvatarCircle(
                                    text: name.isEmpty ? "?" : name,
                                    size: 88,
                                    tint: .pbAccent,
                                    imageData: photoData
                                )
                                ZStack {
                                    Circle().fill(Color.pbAccent)
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                                .frame(width: 26, height: 26)
                                .offset(x: 2, y: 2)
                            }
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.pbBackground)
                    .padding(.vertical, 8)
                }

                Section("基本信息") {
                    TextField("客户姓名", text: $name)
                    TextField("手机号（选填）", text: $phone)
                        .keyboardType(.phonePad)
                }
                Section("标签") {
                    Picker("分组", selection: $tag) {
                        Text("普通").tag("")
                        Text("新客").tag("新客")
                        Text("VIP").tag("VIP")
                    }
                    .pickerStyle(.segmented)
                }

                Section("来源") {
                    Picker("客户来源", selection: $source) {
                        Text("未设置").tag(CustomerSource?.none)
                        ForEach(CustomerSource.allCases) { item in
                            Text(item.rawValue).tag(CustomerSource?.some(item))
                        }
                    }
                }

                Section("偏好档案") {
                    TextField("例如：偏爱裸粉色、对香味敏感、护理时轻手法", text: $preferenceNote, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("回访") {
                    Toggle("需要回访", isOn: Binding(
                        get: { followUpDueDate != nil },
                        set: { needsFollowUp in
                            followUpDueDate = needsFollowUp ? (followUpDueDate ?? Date()) : nil
                        }
                    ))
                    if followUpDueDate != nil {
                        DatePicker("回访日期", selection: Binding(
                            get: { followUpDueDate ?? Date() },
                            set: { followUpDueDate = $0 }
                        ), displayedComponents: .date)
                    }
                    TextField("回访备注", text: $lastFollowUpNote, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(isEditing ? "编辑客户" : "新建客户")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存", action: save)
                        .bold()
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let customer {
                    name = customer.name
                    phone = customer.phone
                    tag = customer.tag
                    source = customer.source
                    preferenceNote = customer.preferenceNote
                    followUpDueDate = customer.followUpDueDate
                    lastFollowUpNote = customer.lastFollowUpNote
                    photoData = customer.photoData
                }
            }
            .onChange(of: selectedPhoto) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        // Compress to reasonable size
                        photoData = img.jpegData(compressionQuality: 0.6)
                    }
                }
            }
            .alert("无法保存", isPresented: $showValidationAlert) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text(validationMessage)
            }
        }
    }

    private func save() {
        let trimmedName = canonicalCustomerName(name)
        let normalizedPhone = normalizedPhoneDigits(phone)
        let trimmedPreference = preferenceNote.trimmingCharacters(in: .whitespacesAndNewlines)

        if let duplicate = matchingCustomer(in: allCustomers, name: trimmedName, phone: normalizedPhone, excluding: customer?.id) {
            validationMessage = "已有客户“\(duplicate.name)”使用相同姓名或手机号，请直接编辑原档案，避免重复创建。"
            showValidationAlert = true
            return
        }

        if let customer {
            let previousNameKey = customer.normalizedNameKey
            customer.name = trimmedName
            customer.phone = normalizedPhone
            customer.tag = tag
            customer.source = source
            customer.preferenceNote = trimmedPreference
            customer.followUpDueDate = followUpDueDate
            customer.lastFollowUpNote = lastFollowUpNote.trimmingCharacters(in: .whitespacesAndNewlines)
            customer.photoData = photoData

            for appointment in allAppointments where appointment.customerID == customer.id || normalizedLookupKey(appointment.customerName) == previousNameKey {
                appointment.customerID = customer.id
                appointment.customerName = trimmedName
            }

            for package in allPackages where package.customerID == customer.id || normalizedLookupKey(package.customerName) == previousNameKey {
                package.customerID = customer.id
                package.customerName = trimmedName
            }

            _ = syncCustomerSummary(customer, appointments: allAppointments)
        } else {
            let newCustomer = Customer(
                name: trimmedName,
                phone: normalizedPhone,
                lastVisit: .distantPast,
                tag: tag,
                source: source,
                preferenceNote: trimmedPreference,
                followUpDueDate: followUpDueDate,
                lastFollowUpNote: lastFollowUpNote.trimmingCharacters(in: .whitespacesAndNewlines),
                photoData: photoData
            )
            modelContext.insert(newCustomer)
        }
        try? modelContext.save()
        dismiss()
    }
}
