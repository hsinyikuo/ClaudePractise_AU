import SwiftUI
import SwiftData

/// 日期一律用「年月日」整數(例如 20261217)儲存與比較,
/// 這樣換時區(台灣 → 澳洲)也不會差一天。
enum TripSettings {
    static let startKey = "tripStartYMD"
    static let autoKey = "autoCompleteEnabled"
    static let lastRunKey = "autoCompleteLastRunYMD"

    static func encode(_ date: Date) -> Int {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return (c.year ?? 0) * 10000 + (c.month ?? 0) * 100 + (c.day ?? 0)
    }

    static func startDate(from ymd: Int) -> Date? {
        guard ymd > 0 else { return nil }
        let comps = DateComponents(year: ymd / 10000, month: ymd / 100 % 100, day: ymd % 100)
        return Calendar.current.date(from: comps)
    }

    /// Day n 對應的實際日期
    static func date(forDay n: Int, startYMD: Int) -> Date? {
        guard let start = startDate(from: startYMD) else { return nil }
        return Calendar.current.date(byAdding: .day, value: n - 1, to: start)
    }

    /// 立刻把出發日期寫入本機,不等系統排程寫入
    static func saveStartDate(_ date: Date) {
        let defaults = UserDefaults.standard
        let ymd = encode(date)
        guard ymd != defaults.integer(forKey: startKey) else { return }
        defaults.set(ymd, forKey: startKey)
        // 出發日期改了,重新從頭判斷哪些日子已過
        defaults.set(0, forKey: lastRunKey)
        defaults.synchronize()
    }
}

enum AutoComplete {
    /// 把「日期已經過了」的行程自動標為已完成。
    /// 只處理上次執行之後新變成「已過」的日子,
    /// 所以你手動取消勾選的舊行程,不會被再次改回去。
    static func apply(_ context: ModelContext) {
        let defaults = UserDefaults.standard
        let startYMD = defaults.integer(forKey: TripSettings.startKey)
        let enabled = defaults.object(forKey: TripSettings.autoKey) as? Bool ?? true
        guard startYMD > 0, enabled else { return }

        let todayYMD = TripSettings.encode(Date())
        let lastRun = defaults.integer(forKey: TripSettings.lastRunKey)
        guard let days = try? context.fetch(FetchDescriptor<TripDay>()) else { return }

        var changed = false
        for day in days where !day.isDone {
            guard let date = TripSettings.date(forDay: day.dayNumber, startYMD: startYMD) else { continue }
            let ymd = TripSettings.encode(date)
            if ymd < todayYMD && ymd >= lastRun {
                day.isDone = true
                changed = true
            }
        }
        if changed { try? context.save() }
        defaults.set(todayYMD, forKey: TripSettings.lastRunKey)
        defaults.synchronize()
    }
}

struct TripSettingsSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @AppStorage(TripSettings.startKey) private var startYMD: Int = 0
    @AppStorage(TripSettings.autoKey) private var autoEnabled: Bool = true
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("出發日期(Day 1)", selection: $date, displayedComponents: .date)
                } footer: {
                    Text("設定 Day 1 是哪一天,每一天就會對應到實際日期。選好後請按右上角「完成」儲存。")
                }

                Section {
                    Toggle("過了當天自動標為已完成", isOn: $autoEnabled)
                } footer: {
                    Text("例如 Day 1 是 12/17,到了 12/18 就會自動把 Day 1 標為已完成,不論景點有沒有走完。以手機當時所在時區的日期為準。你手動取消勾選的舊行程不會被改回去。")
                }
            }
            .navigationTitle("旅程設定")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if let d = TripSettings.startDate(from: startYMD) { date = d }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        // 按完成才儲存,並立刻寫入本機
                        TripSettings.saveStartDate(date)
                        AutoComplete.apply(context)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
