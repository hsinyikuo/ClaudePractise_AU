import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var allStops: [Stop]
    @AppStorage(TripSettings.startKey) private var startYMD: Int = 0

    private var missedCount: Int {
        allStops.filter { $0.isMissed(startYMD: startYMD) }.count
    }

    var body: some View {
        TabView {
            ItineraryView()
                .tabItem { Label("行程", systemImage: "list.bullet") }
            MapTabView()
                .tabItem { Label("地圖", systemImage: "map") }
            MissedView()
                .tabItem { Label("遺珠", systemImage: "exclamationmark.circle") }
                .badge(missedCount)
            BookingListView()
                .tabItem { Label("預約", systemImage: "ticket") }
            BudgetView()
                .tabItem { Label("預算", systemImage: "dollarsign.circle") }
        }
        .task {
            SeedData.insertIfNeeded(context)
            AutoComplete.apply(context)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                AutoComplete.apply(context)
            } else {
                // 離開前景(回主畫面、切換 App)時,立刻把資料寫入
                try? context.save()
            }
        }
        // App 開著時剛好跨過午夜
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            AutoComplete.apply(context)
        }
    }
}

// MARK: - 行程列表
struct ItineraryView: View {
    @Query(sort: \TripDay.dayNumber) private var days: [TripDay]
    @AppStorage(TripSettings.startKey) private var startYMD: Int = 0
    @Query private var stops: [Stop]
    @State private var showSettings = false
    private let cities = ["墨爾本", "雪梨", "布里斯本"]

    private var missedCount: Int {
        stops.filter { $0.isMissed(startYMD: startYMD) }.count
    }

    private func dateLabel(for day: TripDay) -> String? {
        TripSettings.date(forDay: day.dayNumber, startYMD: startYMD)?
            .formatted(.dateTime.month().day().weekday(.abbreviated))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ProgressView(value: Double(days.filter(\.isDone).count),
                                 total: Double(max(days.count, 1)))
                    Text("已完成 \(days.filter(\.isDone).count) / \(days.count) 天")
                        .font(.footnote).foregroundStyle(.secondary)
                    if missedCount > 0 {
                        Label("有 \(missedCount) 個景點可惜沒去到,到「遺珠」分頁查看",
                              systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                    if startYMD == 0 {
                        Button("設定出發日期,過了的日子自動標為已完成") { showSettings = true }
                            .font(.footnote)
                    }
                }
                ForEach(cities, id: \.self) { city in
                    Section(city) {
                        ForEach(days.filter { $0.city == city }) { day in
                            NavigationLink(value: day) {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text("Day \(day.dayNumber)").bold()
                                        if let label = dateLabel(for: day) {
                                            Text(label).font(.caption2).foregroundStyle(.secondary)
                                        }
                                    }
                                    Text(day.title)
                                    Spacer()
                                    if day.isDone {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.green)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("澳洲 30 天")
            .toolbar {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
            }
            .sheet(isPresented: $showSettings) { TripSettingsSheet() }
            .navigationDestination(for: TripDay.self) { DayDetailView(day: $0) }
        }
    }
}

// MARK: - 需預約清單
struct BookingListView: View {
    @Query(filter: #Predicate<Stop> { $0.needsBooking },
           sort: \Stop.name) private var stops: [Stop]

    var body: some View {
        NavigationStack {
            List(stops) { stop in
                HStack {
                    VStack(alignment: .leading) {
                        Text(stop.name)
                        if let day = stop.day {
                            Text("Day \(day.dayNumber) · \(day.city)")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Toggle("已預約", isOn: Binding(get: { stop.isBooked },
                                                set: { stop.isBooked = $0 }))
                        .labelsHidden()
                }
            }
            .navigationTitle("需預約項目")
        }
    }
}
