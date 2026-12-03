import SwiftUI
import SwiftData

// MARK: - 判斷邏輯
extension TripDay {
    /// 這一天的日期已經過了(需要先設定出發日期)
    func isPast(startYMD: Int) -> Bool {
        guard let d = TripSettings.date(forDay: dayNumber, startYMD: startYMD) else { return false }
        return TripSettings.encode(d) < TripSettings.encode(Date())
    }
}

extension Stop {
    /// 機場(航班)與備案景點不算「可惜沒去到」
    var canBeMissed: Bool { !name.contains("機場") && !name.contains("備案") }

    /// 所在的那天已完成或已過,但景點沒標記去過、也沒決定放棄
    func isMissed(startYMD: Int) -> Bool {
        guard canBeMissed, !isVisited, !isDismissed, let day else { return false }
        return day.isDone || day.isPast(startYMD: startYMD)
    }
}

// MARK: - 遺珠分頁
struct MissedView: View {
    @Query private var stops: [Stop]
    @Query(sort: \TripDay.dayNumber) private var days: [TripDay]
    @AppStorage(TripSettings.startKey) private var startYMD: Int = 0
    @State private var moving: Stop?

    private let cities = ["墨爾本", "雪梨", "布里斯本"]

    private var missed: [Stop] {
        stops.filter { $0.isMissed(startYMD: startYMD) }
            .sorted { ($0.day?.dayNumber ?? 0) < ($1.day?.dayNumber ?? 0) }
    }

    private var dismissed: [Stop] {
        stops.filter { $0.isDismissed && $0.canBeMissed }
    }

    var body: some View {
        NavigationStack {
            List {
                if missed.isEmpty {
                    Section {
                        Text("目前沒有遺漏的景點")
                            .foregroundStyle(.secondary)
                    } footer: {
                        Text("在每天的景點列表左邊點圓圈,記錄「已去過」。日子過了還沒標記的景點,會出現在這裡。")
                    }
                }

                if !missed.isEmpty {
                    Text("點景點看詳細內容,左右滑動可快速標記去過、改期或放棄。")
                        .font(.footnote).foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }

                ForEach(cities, id: \.self) { city in
                    let items = missed.filter { $0.day?.city == city }
                    if !items.isEmpty {
                        Section(city) {
                            ForEach(items) { stop in row(stop) }
                        }
                    }
                }

                if !dismissed.isEmpty {
                    Section("已放棄") {
                        ForEach(dismissed) { stop in
                            HStack {
                                Text(stop.name).foregroundStyle(.secondary)
                                Spacer()
                                Button("恢復") { stop.isDismissed = false }
                                    .buttonStyle(.borderless)
                            }
                        }
                    }
                }
            }
            .navigationTitle("可惜沒去到")
            .navigationDestination(for: Stop.self) { stop in
                StopDetailView(stop: stop, days: days, startYMD: startYMD)
            }
            .navigationDestination(for: TripDay.self) { DayDetailView(day: $0) }
            .sheet(item: $moving) { stop in
                MoveStopSheet(stop: stop, days: days, startYMD: startYMD)
            }
        }
    }

    private func row(_ stop: Stop) -> some View {
        NavigationLink(value: stop) {
            VStack(alignment: .leading, spacing: 2) {
                Text(stop.name)
                Text(subtitle(stop)).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .swipeActions(edge: .leading) {
            Button { stop.isVisited = true } label: {
                Label("去過了", systemImage: "checkmark.circle")
            }
            .tint(.green)
        }
        .swipeActions(edge: .trailing) {
            Button { moving = stop } label: {
                Label("改期", systemImage: "calendar.badge.plus")
            }
            .tint(.blue)
            Button { stop.isDismissed = true } label: {
                Label("不去了", systemImage: "xmark.circle")
            }
            .tint(.gray)
        }
    }

    private func subtitle(_ stop: Stop) -> String {
        guard let day = stop.day else { return "" }
        var text = "原訂 Day \(day.dayNumber)"
        if let date = TripSettings.date(forDay: day.dayNumber, startYMD: startYMD) {
            text += " · " + date.formatted(.dateTime.month().day())
        }
        if stop.needsBooking { text += " · 需預約" }
        return text
    }
}

// MARK: - 改期:選一個還沒完成的日子
struct MoveStopSheet: View {
    @Environment(\.dismiss) private var dismiss
    let stop: Stop
    let days: [TripDay]
    let startYMD: Int

    private var candidates: [TripDay] {
        days.filter { !$0.isDone && !$0.isPast(startYMD: startYMD) }
    }
    private var sameCity: [TripDay] { candidates.filter { $0.city == stop.day?.city } }
    private var otherCity: [TripDay] { candidates.filter { $0.city != stop.day?.city } }

    var body: some View {
        NavigationStack {
            List {
                if candidates.isEmpty {
                    Text("沒有可以改期的日子了").foregroundStyle(.secondary)
                }
                if !sameCity.isEmpty {
                    Section("同城市(\(stop.day?.city ?? ""))") {
                        ForEach(sameCity) { dayRow($0) }
                    }
                }
                if !otherCity.isEmpty {
                    Section("其他城市") {
                        ForEach(otherCity) { dayRow($0) }
                    }
                }
            }
            .navigationTitle("改到哪一天")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func dayRow(_ day: TripDay) -> some View {
        Button {
            if stop.rescheduledFrom == nil { stop.rescheduledFrom = stop.day?.dayNumber }
            stop.day = day
            dismiss()
        } label: {
            HStack {
                Text("Day \(day.dayNumber) · \(day.title)")
                Spacer()
                if let date = TripSettings.date(forDay: day.dayNumber, startYMD: startYMD) {
                    Text(date.formatted(.dateTime.month().day()))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .foregroundStyle(.primary)
    }
}
