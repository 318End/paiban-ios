import SwiftData
import SwiftUI

// MARK: - PackageAddView

struct PackageAddView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ServiceItem.name) private var services: [ServiceItem]

    let customerName: String
    var customerID: UUID? = nil
    var existingPackage: ServicePackage? = nil

    @State private var selectedServiceName = ""
    @State private var totalCount = 10
    @State private var purchasePrice = ""
    @State private var note = ""
    @State private var purchaseDate = Date()

    private var isEditMode: Bool { existingPackage != nil }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackdrop().ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        // Service name
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "绑定项目")
                            if services.isEmpty {
                                TextField("项目名称，如「单色美甲」", text: $selectedServiceName)
                                    .padding(14)
                                    .background(Color.pbCard)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(services) { service in
                                            Button {
                                                selectedServiceName = service.name
                                                if purchasePrice.isEmpty {
                                                    purchasePrice = String(format: "%.0f", service.defaultPrice * Double(totalCount) * 0.85)
                                                }
                                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            } label: {
                                                Text(service.name)
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundStyle(selectedServiceName == service.name ? .white : Color.pbText)
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 10)
                                                    .background(selectedServiceName == service.name ? Color.pbAccent : Color.pbCard)
                                                    .overlay(
                                                        Capsule().stroke(Color.pbLine.opacity(selectedServiceName == service.name ? 0 : 0.9), lineWidth: 1)
                                                    )
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 4)
                                }
                                .scrollClipDisabled()
                                TextField("或手动输入项目名称", text: $selectedServiceName)
                                    .padding(14)
                                    .background(Color.pbCard)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(Color.pbLine.opacity(0.9), lineWidth: 1)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }

                        // Count stepper
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "次数")
                            HStack {
                                Button {
                                    if totalCount > 1 { totalCount -= 1 }
                                } label: {
                                    Image(systemName: "minus")
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundStyle(Color.pbAccent)
                                        .frame(width: 44, height: 44)
                                        .background(Color.pbAccentSoft)
                                        .clipShape(Circle())
                                }

                                Spacer()

                                HStack(spacing: 4) {
                                    Text("\(totalCount)")
                                        .font(.system(size: 40, weight: .black, design: .rounded))
                                        .foregroundStyle(Color.pbText)
                                    Text("次")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundStyle(Color.pbSubtext)
                                        .padding(.bottom, 4)
                                }

                                Spacer()

                                Button {
                                    totalCount += 1
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .background(Color.pbAccent)
                                        .clipShape(Circle())
                                }
                            }
                            .padding(.horizontal, 24)
                            .padding(.vertical, 16)
                            .background(Color.pbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                            // Quick count presets
                            HStack(spacing: 8) {
                                ForEach([5, 8, 10, 12, 20], id: \.self) { count in
                                    Button { totalCount = count } label: {
                                        Text("\(count)次")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(totalCount == count ? .white : Color.pbSubtext)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(totalCount == count ? Color.pbAccent : Color.pbCardInset)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }

                        // Price
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "套餐总价")
                            HStack(spacing: 12) {
                                Text("¥")
                                    .font(.system(size: 24, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.pbAccent)
                                TextField("0", text: $purchasePrice)
                                    .keyboardType(.decimalPad)
                                    .font(.system(size: 28, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.pbText)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 16)
                            .background(Color.pbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }

                        // Purchase date
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "购买日期")
                            DatePicker("", selection: $purchaseDate, displayedComponents: .date)
                                .environment(\.locale, Locale(identifier: "zh_CN"))
                                .labelsHidden()
                                .padding(.horizontal, 16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .frame(height: 52)
                                .background(Color.pbCard)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        // Note
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "备注（选填）")
                            TextField("例如：包含补色一次", text: $note, axis: .vertical)
                                .lineLimit(2...4)
                                .padding(14)
                                .background(Color.pbCard)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Color.pbLine.opacity(0.9), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle(isEditMode ? "编辑次卡" : "添加次卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(Color.pbSubtext)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(canSave ? Color.pbAccent : Color.pbMuted)
                        .disabled(!canSave)
                }
            }
            .onAppear {
                if let pkg = existingPackage {
                    selectedServiceName = pkg.serviceName
                    totalCount = pkg.totalCount
                    purchasePrice = String(format: "%.0f", pkg.purchasePrice)
                    note = pkg.note
                    purchaseDate = pkg.purchaseDate
                } else if let first = services.first {
                    selectedServiceName = first.name
                }
            }
        }
    }

    private var canSave: Bool {
        !selectedServiceName.trimmingCharacters(in: .whitespaces).isEmpty && totalCount > 0
    }

    private func save() {
        let price = Double(purchasePrice) ?? 0
        if let pkg = existingPackage {
            pkg.customerID = customerID
            pkg.customerName = customerName
            pkg.serviceName = selectedServiceName
            pkg.totalCount = totalCount
            pkg.purchasePrice = price
            pkg.purchaseDate = purchaseDate
            pkg.note = note
        } else {
            let pkg = ServicePackage(
                customerID: customerID,
                customerName: customerName,
                serviceName: selectedServiceName,
                totalCount: totalCount,
                purchasePrice: price,
                purchaseDate: purchaseDate,
                note: note
            )
            modelContext.insert(pkg)
        }
        try? modelContext.save()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dismiss()
    }
}

// MARK: - SectionLabel helper (local, avoids conflicts with DesignSystem)

private struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(Color.pbSubtext)
            .textCase(.uppercase)
            .tracking(0.5)
    }
}
