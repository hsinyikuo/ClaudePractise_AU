import SwiftUI
import SwiftData
import MapKit

struct DayDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var day: TripDay
    @Query private var allStops: [Stop]
    @AppStorage(TripSettings.startKey) private var startYMD: Int = 0

    @State private var showAddAlert = false
    @State private var newStopName = ""
    @State private var position: MapCameraPosition = .automatic

    private var mappedStops: [Stop] { day.stops.filter(\.hasCoordinate) }

    /// 同城市、其他天沒去到的景點(這一天還沒過才提醒)
    private var catchUp: [Stop] {
        guard !day.isDone, !day.isPast(startYMD: startYMD) else { return [] }
        return allStops.filter {
            $0.isMissed(startYMD: startYMD) && $0.day?.city == day.city && $0.day !== day
        }
    }

    private func moveHere(_ stop: Stop) {
        if stop.rescheduledFrom == nil { stop.rescheduledFrom = stop.day?.dayNumber }
        stop.day = day
    }

    var body: some View {
        List {
            if !mappedStops.isEmpty {
                Section {
                    Map(position: $position) {
                        ForEach(mappedStops) { stop in
                            Marker(stop.name, coordinate: stop.coordinate)
                        }
                    }
                    .frame(height: 220)
                    .listRowInsets(EdgeInsets())
                }
            }

            Section("今日狀態") {
                Toggle("已完成", isOn: $day.isDone)
            }

            Section("景點") {
                ForEach(day.stops) { stop in
                    StopRow(stop: stop)
                }
                .onDelete { offsets in
                    for i in offsets {
                        let stop = day.stops[i]
                        if let id = stop.reminderID { NotificationManager.cancel(id: id) }
                        context.delete(stop)
                    }
                }
                Button {
                    newStopName = ""
                    showAddAlert = true
                } label: {
                    Label("新增景點", systemImage: "plus")
                }
            }

            if !catchUp.isEmpty {
                Section {
                    ForEach(catchUp) { stop in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(stop.name)
                                Text("原訂 Day \(stop.day?.dayNumber ?? 0)")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("加到這天") { moveHere(stop) }
                                .buttonStyle(.borderless)
                        }
                    }
                } header: {
                    Text("之前沒去到,這天可以補")
                } footer: {
                    Text("\(day.city)還有安排了但沒去到的景點。")
                }
            }

            Section("備註") {
                TextField("寫下提醒、預約編號、餐廳…", text: $day.notes, axis: .vertical)
                    .lineLimit(3...10)
            }
        }
        .navigationTitle("Day \(day.dayNumber) · \(day.title)")
        .navigationBarTitleDisplayMode(.inline)
        .alert("新增景點", isPresented: $showAddAlert) {
            TextField("景點名稱", text: $newStopName)
            Button("取消", role: .cancel) {}
            Button("加入") {
                let name = newStopName.trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty else { return }
                let stop = Stop(name: name)
                stop.day = day
                context.insert(stop)
            }
        }
    }
}

// MARK: - 景點列
struct StopRow: View {
    @Bindable var stop: Stop
    @State private var showReminder = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button {
                    stop.isVisited.toggle()
                } label: {
                    Image(systemName: stop.isVisited ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(stop.isVisited ? Color.green : Color.secondary)
                }
                .buttonStyle(.borderless)
                Text(stop.name)
                Spacer()
                if !stop.timeText.isEmpty {
                    Text(stop.timeText).font(.footnote).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 16) {
                if stop.needsBooking {
                    Toggle("已預約", isOn: $stop.isBooked)
                        .font(.footnote)
                        .toggleStyle(.switch)
                        .fixedSize()
                }
                Spacer()
                Button {
                    showReminder = true
                } label: {
                    Image(systemName: stop.reminderDate == nil ? "bell" : "bell.fill")
                }
                .buttonStyle(.borderless)
                if stop.hasCoordinate {
                    Button {
                        stop.openInMaps()
                    } label: {
                        Label("導航", systemImage: "arrow.triangle.turn.up.right.circle")
                            .font(.footnote)
                    }
                    .buttonStyle(.borderless)
                }
            }
            if let date = stop.reminderDate {
                Text("提醒:\(date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote).foregroundStyle(.orange)
            }
            if let from = stop.rescheduledFrom {
                Text("從 Day \(from) 改期")
                    .font(.footnote).foregroundStyle(.purple)
            }
        }
        .padding(.vertical, 2)
        .sheet(isPresented: $showReminder) { ReminderSheet(stop: stop) }
    }
}

// MARK: - 提醒設定
struct ReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var stop: Stop
    @State private var date = Date()
    @State private var permissionDenied = false

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("提醒時間", selection: $date)
                Text("提醒會在手機當時所在時區的這個時間響起。例如設定 18:30,人到澳洲後就是當地 18:30。")
                    .font(.footnote).foregroundStyle(.secondary)
                if permissionDenied {
                    Text("通知權限被關閉,請到「設定 → 通知」開啟。")
                        .font(.footnote).foregroundStyle(.red)
                }
                if stop.reminderDate != nil {
                    Button("移除提醒", role: .destructive) {
                        if let id = stop.reminderID { NotificationManager.cancel(id: id) }
                        stop.reminderDate = nil
                        stop.reminderID = nil
                        dismiss()
                    }
                }
            }
            .navigationTitle(stop.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("儲存") { save() } }
            }
            .onAppear { if let d = stop.reminderDate { date = d } }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        Task {
            guard await NotificationManager.requestAuthorization() else {
                permissionDenied = true
                return
            }
            let id = stop.reminderID ?? UUID().uuidString
            await NotificationManager.schedule(
                id: id,
                title: "Day \(stop.day?.dayNumber ?? 0):\(stop.name)",
                body: stop.needsBooking ? "記得確認預約與出發時間" : "該出發囉",
                at: date)
            stop.reminderID = id
            stop.reminderDate = date
            dismiss()
        }
    }
}

// MARK: - 共用:開啟 Apple 地圖導航
extension Stop {
    func openInMaps() {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        item.name = name
        item.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }
}
