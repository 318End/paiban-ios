import SwiftData
import SwiftUI

// MARK: - ExpenseView

struct ExpenseView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @State private var showAddExpense = false
    @State private var editingExpense: Expense? = nil
    @State private var selectedMonth = Date()

    private let calendar = Calendar.current

    private var filteredExpenses: [Expense] {
        expenses.filter { calendar.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
    }

    private var totalExpense: Double {
        filteredExpenses.reduce(0) { $0 + $1.amount }
    }

    private var categoryBreakdown: [(ExpenseCategory, Double)] {
        var map: [ExpenseCategory: Double] = [:]
        for exp in filteredExpenses {
            map[exp.category, default: 0] += exp.amount
        }
        return map.sorted { $0.value > $1.value }
    }

    private var monthLabel: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月"
        return f.string(from: selectedMonth)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {

                // Month nav
                HStack(spacing: 16) {
                    Button {
                        selectedMonth = calendar.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.pbAccent)
                            .frame(width: 38, height: 38)
                            .background(Color.pbAccentSoft)
                            .clipShape(Circle())
                    }
                    Spacer()
                    Text(monthLabel)
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundStyle(Color.pbText)
                    Spacer()
                    Button {
                        let next = calendar.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
                        if next <= Date() { selectedMonth = next }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.pbAccent)
                            .frame(width: 38, height: 38)
                            .background(Color.pbAccentSoft)
                            .clipShape(Circle())
                    }
                }

                // Total card
                VStack(alignment: .leading, spacing: 10) {
                    Text("本月总支出")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.pbSubtext)
                    Text(totalExpense.yuanText)
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundStyle(Color.pbText)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    Text("\(filteredExpenses.count) 笔支出记录")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.pbMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
                .background(
                    LinearGradient(colors: [Color.pbCardRaised, Color.pbCardSoft], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.pbLine.opacity(0.55), lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.035), radius: 18, y: 8)

                // Category breakdown
                if !categoryBreakdown.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("分类汇总")
                            .font(.system(size: 20, weight: .black, design: .rounded))

                        VStack(spacing: 12) {
                            ForEach(categoryBreakdown, id: \.0) { cat, amount in
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle().fill(cat.color.opacity(0.14))
                                        Image(systemName: cat.icon)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(cat.color)
                                    }
                                    .frame(width: 40, height: 40)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(cat.rawValue)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(Color.pbText)
                                        // Progress bar
                                        if totalExpense > 0 {
                                            GeometryReader { geo in
                                                ZStack(alignment: .leading) {
                                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                        .fill(Color.pbLine)
                                                        .frame(height: 4)
                                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                        .fill(cat.color)
                                                        .frame(width: geo.size.width * (amount / totalExpense), height: 4)
                                                }
                                            }
                                            .frame(height: 4)
                                        }
                                    }

                                    Spacer()

                                    Text(amount.yuanText)
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(cat.color)
                                }
                            }
                        }
                        .padding(18)
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }

                // List
                VStack(alignment: .leading, spacing: 14) {
                    Text("明细")
                        .font(.system(size: 20, weight: .black, design: .rounded))

                    if filteredExpenses.isEmpty {
                        EmptyHint(
                            icon: "cart",
                            title: "本月没有支出记录",
                            subtitle: "点击右上角 + 记录一笔支出。"
                        )
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(filteredExpenses.enumerated()), id: \.element.id) { index, exp in
                                ExpenseRow(expense: exp)
                                    .contextMenu {
                                        Button { editingExpense = exp } label: {
                                            Label("编辑", systemImage: "pencil")
                                        }
                                        Button(role: .destructive) {
                                            modelContext.delete(exp)
                                            try? modelContext.save()
                                        } label: {
                                            Label("删除", systemImage: "trash")
                                        }
                                    }
                                if index != filteredExpenses.count - 1 {
                                    Divider().padding(.leading, 68)
                                }
                            }
                        }
                        .background(Color.pbCard)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(AppBackdrop().ignoresSafeArea())
        .navigationTitle("支出记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAddExpense = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(Color.pbAccent)
                        .frame(width: 34, height: 34)
                        .background(Color.pbCard.opacity(0.9))
                        .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1.2))
                        .clipShape(Circle())
                }
            }
        }
        .sheet(isPresented: $showAddExpense) {
            ExpenseEditSheet(expense: nil)
        }
        .sheet(item: $editingExpense) { exp in
            ExpenseEditSheet(expense: exp)
        }
    }
}

// MARK: - ExpenseRow

private struct ExpenseRow: View {
    let expense: Expense

    private var dateText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日"
        return f.string(from: expense.date)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(expense.category.color.opacity(0.13))
                Image(systemName: expense.category.icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(expense.category.color)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.category.rawValue)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.pbText)
                Text(expense.note.isEmpty ? dateText : "\(dateText) · \(expense.note)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.pbSubtext)
                    .lineLimit(1)
            }

            Spacer()

            Text("−\(expense.amount.yuanText)")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.78, green: 0.40, blue: 0.38))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

// MARK: - ExpenseEditSheet

struct ExpenseEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var expense: Expense?

    @State private var selectedCategory: ExpenseCategory = .material
    @State private var amountText = ""
    @State private var note = ""
    @State private var date = Date()

    private var isEditMode: Bool { expense != nil }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackdrop().ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        // Category
                        VStack(alignment: .leading, spacing: 12) {
                            Text("支出分类")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.pbSubtext)
                                .textCase(.uppercase)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                ForEach(ExpenseCategory.allCases) { cat in
                                    Button { selectedCategory = cat } label: {
                                        VStack(spacing: 8) {
                                            ZStack {
                                                Circle()
                                                    .fill(selectedCategory == cat ? cat.color : cat.color.opacity(0.12))
                                                Image(systemName: cat.icon)
                                                    .font(.system(size: 18, weight: .bold))
                                                    .foregroundStyle(selectedCategory == cat ? .white : cat.color)
                                            }
                                            .frame(width: 52, height: 52)
                                            Text(cat.rawValue)
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundStyle(selectedCategory == cat ? Color.pbText : Color.pbSubtext)
                                                .multilineTextAlignment(.center)
                                                .lineLimit(2)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(selectedCategory == cat ? Color.pbCard : Color.pbCardSoft)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(selectedCategory == cat ? cat.color.opacity(0.4) : Color.pbLine.opacity(0.5), lineWidth: 1.5)
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    }
                                }
                            }
                        }

                        // Amount
                        VStack(alignment: .leading, spacing: 10) {
                            Text("金额")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.pbSubtext)
                                .textCase(.uppercase)
                            HStack(spacing: 12) {
                                Text("¥")
                                    .font(.system(size: 28, weight: .black, design: .rounded))
                                    .foregroundStyle(Color(red: 0.78, green: 0.40, blue: 0.38))
                                TextField("0", text: $amountText)
                                    .keyboardType(.decimalPad)
                                    .font(.system(size: 36, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.pbText)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 18)
                            .background(Color.pbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }

                        // Date
                        VStack(alignment: .leading, spacing: 10) {
                            Text("日期")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.pbSubtext)
                                .textCase(.uppercase)
                            DatePicker("", selection: $date, in: ...Date(), displayedComponents: .date)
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
                            Text("备注（选填）")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.pbSubtext)
                                .textCase(.uppercase)
                            TextField("例如：购买凝胶甲油 10 瓶", text: $note, axis: .vertical)
                                .lineLimit(2...3)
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
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle(isEditMode ? "编辑支出" : "记录支出")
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
                if let exp = expense {
                    selectedCategory = exp.category
                    amountText = String(format: "%.0f", exp.amount)
                    note = exp.note
                    date = exp.date
                }
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(28)
    }

    private var canSave: Bool {
        (Double(amountText) ?? 0) > 0
    }

    private func save() {
        let amount = Double(amountText) ?? 0
        if let exp = expense {
            exp.category = selectedCategory
            exp.amount = amount
            exp.note = note
            exp.date = date
        } else {
            let exp = Expense(date: date, category: selectedCategory, amount: amount, note: note)
            modelContext.insert(exp)
        }
        try? modelContext.save()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dismiss()
    }
}
