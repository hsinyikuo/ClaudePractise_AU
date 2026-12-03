import SwiftUI
import SwiftData
import MapKit

struct StopDetailView: View {
    @Bindable var stop: Stop
    let days: [TripDay]
    let startYMD: Int

    @State private var showMove = false
    @State private var showReminder = false
    @State private var position: MapCameraPosition = .automatic

    private var scheduleText: String {
        guard let day = stop.day else { return "未安排" }
        var text = "Day \(day.dayNumber)"
        if let date = TripSettings.date(forDay: day.dayNumber, startYMD: startYMD) {
            text += " · " + date.formatted(.dateTime.month().day().weekday(.abbreviated))
        }
        return text
    }

    var body: some View {
        List {
            if stop.hasCoordinate {
                Section {
                    Map(position: $position) {
                        Marker(stop.name, coordinate: stop.coordinate)
                    }
                    .frame(height: 220)
                    .listRowInsets(EdgeInsets())
                }
                Section {
                    Button {
                        stop.openInMaps()
                    } label: {
                        Label("用 Apple 地圖導航", systemImage: "arrow.triangle.turn.up.right.circle")
                    }
                }
            }

            Section("資訊") {
                LabeledContent("目前安排", value: scheduleText)
                if let from = stop.rescheduledFrom {
                    LabeledContent("原訂", value: "Day \(from)")
                }
                if let city = stop.day?.city {
                    LabeledContent("城市", value: city)
                }
                if !stop.timeText.isEmpty {
                    LabeledContent("時段", value: stop.timeText)
                }
                if stop.needsBooking {
                    Toggle("已預約", isOn: $stop.isBooked)
                }
            }

            Section("狀態") {
                Toggle("已去過", isOn: $stop.isVisited)
                Toggle("不去了", isOn: $stop.isDismissed)
                Button {
                    showReminder = true
                } label: {
                    if let date = stop.reminderDate {
                        Label("提醒:\(date.formatted(date: .abbreviated, time: .shortened))",
                              systemImage: "bell.fill")
                    } else {
                        Label("設定提醒", systemImage: "bell")
                    }
                }
            }

            Section("備註") {
                TextField("預約編號、營業時間、想吃什麼…", text: $stop.note, axis: .vertical)
                    .lineLimit(3...10)
            }

            if stop.isMissed(startYMD: startYMD) {
                Section {
                    Button {
                        showMove = true
                    } label: {
                        Label("改到其他天", systemImage: "calendar.badge.plus")
                    }
                } footer: {
                    Text("這個景點所在的日子已經過了,可以改到還沒完成的日子再去。")
                }
            }

            if let day = stop.day {
                Section {
                    NavigationLink(value: day) {
                        Text("查看 Day \(day.dayNumber) · \(day.title)")
                    }
                }
            }
        }
        .navigationTitle(stop.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showMove) {
            MoveStopSheet(stop: stop, days: days, startYMD: startYMD)
        }
        .sheet(isPresented: $showReminder) {
            ReminderSheet(stop: stop)
        }
    }
}
