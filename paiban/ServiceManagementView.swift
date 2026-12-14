import SwiftData
import SwiftUI

struct ServiceManagementView: View {
    @Query(sort: \ServiceItem.name) private var services: [ServiceItem]
    @Environment(\.modelContext) private var modelContext
    @State private var editingService: ServiceItem?
    @State private var isCreating = false

    var body: some View {
        List {
            ForEach(services) { service in
                Button {
                    editingService = service
                } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(service.name)
                                .font(.system(size: 17, weight: .semibold))
                            Text("\(service.category) · 约 \(service.defaultDuration) 分钟")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color.pbSubtext)
                        }
                        Spacer()
                        Text(service.defaultPrice.yuanText)
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundStyle(Color.pbAccent)
                    }
                }
                .foregroundStyle(Color.pbText)
            }
            .onDelete(perform: deleteServices)
        }
        .navigationTitle("服务项目管理")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isCreating = true
                } label: {
                    Image(systemName: "plus").bold()
                }
            }
        }
        .sheet(item: $editingService) { service in
            ServiceEditSheet(service: service)
        }
        .sheet(isPresented: $isCreating) {
            ServiceEditSheet(service: nil)
        }
    }

    private func deleteServices(_ offsets: IndexSet) {
        for index in offsets { modelContext.delete(services[index]) }
        try? modelContext.save()
    }
}

struct ServiceEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var service: ServiceItem?

    @State private var name = ""
    @State private var category = "美甲"
    @State private var price: Double = 128
    @State private var duration: Int = 60

    private let categoryOptions = ["美甲", "美睫", "护理", "美发", "纹绣", "宠物美容", "其他"]

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("项目名称", text: $name)
                    Picker("分类", selection: $category) {
                        ForEach(categoryOptions, id: \.self) { Text($0) }
                    }
                }
                Section("默认价格与时长") {
                    HStack {
                        Text("价格")
                        Spacer()
                        TextField("0", value: $price, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 120)
                    }
                    Stepper("时长 \(duration) 分钟", value: $duration, in: 15...300, step: 15)
                }
            }
            .navigationTitle(service == nil ? "新建服务" : "编辑服务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存", action: save).bold().disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let service {
                    name = service.name
                    category = service.category
                    price = service.defaultPrice
                    duration = service.defaultDuration
                }
            }
        }
    }

    private func save() {
        if let service {
            service.name = name
            service.category = category
            service.defaultPrice = price
            service.defaultDuration = duration
        } else {
            modelContext.insert(ServiceItem(name: name, category: category, defaultPrice: price, defaultDuration: duration))
        }
        try? modelContext.save()
        dismiss()
    }
}
