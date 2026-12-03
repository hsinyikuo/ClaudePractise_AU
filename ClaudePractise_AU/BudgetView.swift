import SwiftUI
import SwiftData

private func money(_ value: Double, _ code: String) -> String {
    value.formatted(.currency(code: code)
        .precision(.fractionLength(code == "TWD" ? 0 : 2)))
}

struct BudgetView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]

    @AppStorage("budgetAUD") private var budget: Double = 0
    @AppStorage("audToTwd") private var rate: Double = 0   // 1 AUD = ? TWD,自行填寫
    @AppStorage("rateUpdatedAt") private var rateUpdatedAt: Double = 0
    @State private var showAdd = false
    @State private var isRefreshing = false
    @State private var rateFailed = false

    private func refreshRate() async {
        isRefreshing = true
        rateFailed = !(await RateService.refreshStoredRate())
        isRefreshing = false
    }

    /// 換算成澳幣;台幣但沒填匯率時回傳 nil
    private func aud(_ e: Expense) -> Double? {
        if e.currency == TripCurrency.aud.rawValue { return e.amount }
        return rate > 0 ? e.amount / rate : nil
    }

    private var total: Double { expenses.compactMap { aud($0) }.reduce(0, +) }

    private var unconvertedTWD: Double {
        expenses.filter { aud($0) == nil }.reduce(0) { $0 + $1.amount }
    }

    private func sum(category: ExpenseCategory) -> Double {
        expenses.filter { $0.category == category.rawValue }
            .compactMap { aud($0) }.reduce(0, +)
    }

    private func sum(city: String) -> Double {
        expenses.filter { $0.city == city }
            .compactMap { aud($0) }.reduce(0, +)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("已花費(換算澳幣)", value: money(total, "AUD"))
                    if rate > 0 {
                        LabeledContent("約合台幣", value: money(total * rate, "TWD"))
                    }
                    if unconvertedTWD > 0 {
                        Text("有 \(money(unconvertedTWD, "TWD")) 的台幣花費尚未計入,請在下方填寫匯率。")
                            .font(.footnote).foregroundStyle(.orange)
                    }
                    if budget > 0 {
                        ProgressView(value: min(total, budget), total: budget)
                            .tint(total > budget ? .red : .accentColor)
                        Text(total > budget
                             ? "已超出預算 \(money(total - budget, "AUD"))"
                             : "剩餘 \(money(budget - total, "AUD"))")
                            .font(.footnote)
                            .foregroundStyle(total > budget ? .red : .secondary)
                    }
                } header: {
                    Text("總覽")
                }

                Section {
                    LabeledContent("總預算 (AUD)") {
                        TextField("0", value: $budget, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("匯率 1 AUD = TWD") {
                        TextField("0", value: $rate, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    Button {
                        Task { await refreshRate() }
                    } label: {
                        HStack {
                            Label("抓取最新匯率", systemImage: "arrow.clockwise")
                            if isRefreshing {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isRefreshing)
                    if rateUpdatedAt > 0 {
                        Text("匯率更新時間:\(Date(timeIntervalSince1970: rateUpdatedAt).formatted(date: .abbreviated, time: .shortened))")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    if rateFailed {
                        Text("取得匯率失敗,請檢查網路後再試,或手動填寫。")
                            .font(.footnote).foregroundStyle(.red)
                    }
                } header: {
                    Text("設定")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("台幣花費會依這個匯率換算成澳幣統計。也可以手動輸入匯率。")
                        Text("匯率資料來源:[ExchangeRate-API](https://www.exchangerate-api.com),每日更新一次,僅供參考,實際以刷卡或換匯時的匯率為準。")
                    }
                }

                Section("依類別(澳幣)") {
                    ForEach(ExpenseCategory.allCases, id: \.self) { cat in
                        LabeledContent(cat.rawValue, value: money(sum(category: cat), "AUD"))
                    }
                }

                Section("依城市(澳幣)") {
                    ForEach(["墨爾本", "雪梨", "布里斯本"], id: \.self) { city in
                        LabeledContent(city, value: money(sum(city: city), "AUD"))
                    }
                }

                Section("明細") {
                    if expenses.isEmpty {
                        Text("還沒有記錄,按右上角 + 新增").foregroundStyle(.secondary)
                    }
                    ForEach(expenses) { e in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(e.title)
                                Text("\(e.category) · \(e.city) · \(e.date.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text(money(e.amount, e.currency))
                                if e.currency != TripCurrency.aud.rawValue, let a = aud(e) {
                                    Text("≈ \(money(a, "AUD"))")
                                        .font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        for i in offsets { context.delete(expenses[i]) }
                    }
                }
            }
            .navigationTitle("預算")
            .onChange(of: rate) { _, _ in
                rateUpdatedAt = Date().timeIntervalSince1970
            }
            .toolbar {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $showAdd) { AddExpenseSheet() }
        }
    }
}

struct AddExpenseSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("audToTwd") private var rate: Double = 0
    @AppStorage("lastCurrency") private var lastCurrency: String = TripCurrency.aud.rawValue

    @State private var title = ""
    @State private var amount: Double = 0
    @State private var currency = TripCurrency.aud
    @State private var category = ExpenseCategory.food
    @State private var city = "墨爾本"
    @State private var date = Date()
    @State private var isFetchingRate = false

    var body: some View {
        NavigationStack {
            Form {
                Picker("幣別", selection: $currency) {
                    ForEach(TripCurrency.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                .pickerStyle(.menu)

                TextField("項目(例如 午餐)", text: $title)

                VStack(alignment: .leading, spacing: 4) {
                    TextField("金額 (\(currency.rawValue))", value: $amount, format: .number)
                        .keyboardType(.decimalPad)
                    if isFetchingRate {
                        Text("正在取得最新匯率…")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else if currency == .twd, rate > 0, amount > 0 {
                        Text("約 \(money(amount / rate, "AUD"))")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }

                Picker("類別", selection: $category) {
                    ForEach(ExpenseCategory.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Picker("城市", selection: $city) {
                    ForEach(["墨爾本", "雪梨", "布里斯本"], id: \.self) { Text($0).tag($0) }
                }
                DatePicker("日期", selection: $date, displayedComponents: .date)
            }
            .navigationTitle("新增花費")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                currency = TripCurrency(rawValue: lastCurrency) ?? .aud
                refreshRateIfNeeded()
            }
            .onChange(of: currency) { _, _ in refreshRateIfNeeded() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        let name = title.trimmingCharacters(in: .whitespaces)
                        guard !name.isEmpty, amount > 0 else { return }
                        context.insert(Expense(title: name, amount: amount,
                                               currency: currency.rawValue,
                                               category: category.rawValue,
                                               city: city, date: date))
                        lastCurrency = currency.rawValue
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
    }

    /// 選到台幣,且沒有匯率或匯率超過 12 小時沒更新時,自動抓最新匯率
    private func refreshRateIfNeeded() {
        guard currency == .twd, !isFetchingRate, RateService.needsRefresh else { return }
        Task {
            isFetchingRate = true
            await RateService.refreshStoredRate()
            isFetchingRate = false
        }
    }
}
