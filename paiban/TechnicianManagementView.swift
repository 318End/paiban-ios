import PhotosUI
import SwiftData
import SwiftUI

struct TechnicianManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Technician.sortOrder) private var technicians: [Technician]
    @Query private var appointments: [Appointment]
    @Query private var templates: [AppointmentTemplate]
    @State private var showAddSheet = false
    @State private var editingTechnician: Technician?

    var body: some View {
        List {
            if technicians.isEmpty {
                ContentUnavailableView(
                    "暂无人员",
                    systemImage: "person.2.slash",
                    description: Text("点击右上角 + 添加第一位人员")
                )
                .listRowBackground(Color.pbBackground)
            }
            ForEach(technicians) { tech in
                TechnicianRow(technician: tech)
                    .onTapGesture { editingTechnician = tech }
                    .listRowBackground(Color.pbCard)
                    .listRowSeparatorTint(Color.pbLine)
            }
            .onDelete(perform: deleteTechnicians)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppBackdrop().ignoresSafeArea())
        .navigationTitle("人员管理")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.pbAccent)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            TechnicianEditSheet(technician: nil, onSave: { name, specialty, phone, photoData in
                let tech = Technician(
                    name: name,
                    specialty: specialty,
                    phone: phone,
                    isActive: true,
                    sortOrder: technicians.count,
                    photoData: photoData
                )
                modelContext.insert(tech)
                try? modelContext.save()
            })
        }
        .sheet(item: $editingTechnician) { tech in
            TechnicianEditSheet(technician: tech, onSave: { name, specialty, phone, photoData in
                let previousName = tech.name
                tech.name = name
                tech.specialty = specialty
                tech.phone = phone
                tech.photoData = photoData
                for appointment in appointments where appointment.technicianID == tech.id || appointment.technicianName == previousName {
                    appointment.technicianID = tech.id
                    appointment.technicianName = name
                }
                for template in templates where template.technicianID == tech.id || template.technicianName == previousName {
                    template.technicianID = tech.id
                    template.technicianName = name
                }
                try? modelContext.save()
            })
        }
    }

    private func deleteTechnicians(at offsets: IndexSet) {
        for i in offsets {
            modelContext.delete(technicians[i])
        }
        try? modelContext.save()
    }
}

private struct TechnicianRow: View {
    let technician: Technician

    var body: some View {
        HStack(spacing: 14) {
            AvatarCircle(text: technician.name, size: 44, tint: technician.isActive ? .pbAccent : .pbMuted, imageData: technician.photoData)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(technician.name)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.pbText)
                    if !technician.isActive {
                        Text("休息")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.pbMuted)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.pbLine)
                            .clipShape(Capsule())
                    }
                }
                if !technician.specialty.isEmpty {
                    Text(technician.specialty)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.pbSubtext)
                }
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { technician.isActive },
                set: { technician.isActive = $0 }
            ))
            .labelsHidden()
            .tint(Color.pbAccent)
        }
        .padding(.vertical, 6)
    }
}

struct TechnicianEditSheet: View {
    let technician: Technician?
    let onSave: (String, String, String, Data?) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var specialty = ""
    @State private var phone = ""
    @State private var photoData: Data?
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                // Avatar picker
                Section {
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                AvatarCircle(
                                    text: name.isEmpty ? "?" : name,
                                    size: 80,
                                    tint: .pbAccent,
                                    imageData: photoData
                                )
                                ZStack {
                                    Circle().fill(Color.pbAccent)
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                                .frame(width: 24, height: 24)
                                .offset(x: 2, y: 2)
                            }
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.pbBackground)
                    .padding(.vertical, 6)
                }

                Section("基本信息") {
                    TextField("人员姓名 *", text: $name)
                    TextField("专项技能（如：美甲、美睫）", text: $specialty)
                }
                Section("联系方式") {
                    TextField("手机号码", text: $phone)
                        .keyboardType(.phonePad)
                }
            }
            .navigationTitle(technician == nil ? "添加人员" : "编辑人员")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(Color.pbSubtext)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        let n = name.trimmingCharacters(in: .whitespaces)
                        guard !n.isEmpty else { return }
                        onSave(n, specialty.trimmingCharacters(in: .whitespaces), phone.trimmingCharacters(in: .whitespaces), photoData)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(name.trimmingCharacters(in: .whitespaces).isEmpty ? Color.pbMuted : Color.pbAccent)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let tech = technician {
                    name = tech.name
                    specialty = tech.specialty
                    phone = tech.phone
                    photoData = tech.photoData
                }
            }
            .onChange(of: selectedPhoto) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        photoData = img.jpegData(compressionQuality: 0.6)
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(28)
    }
}
