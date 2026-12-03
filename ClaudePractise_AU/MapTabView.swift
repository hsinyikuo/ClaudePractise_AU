import SwiftUI
import SwiftData
import MapKit

struct MapTabView: View {
    @Query private var stops: [Stop]
    @State private var city = "全部"
    @State private var selected: Stop?
    @State private var position: MapCameraPosition = .automatic

    private let cities = ["全部", "墨爾本", "雪梨", "布里斯本"]

    private var filtered: [Stop] {
        stops.filter { $0.hasCoordinate && (city == "全部" || $0.day?.city == city) }
    }

    private func tint(for city: String?) -> Color {
        switch city {
        case "墨爾本": return .blue
        case "雪梨": return .orange
        case "布里斯本": return .green
        default: return .gray
        }
    }

    var body: some View {
        NavigationStack {
            Map(position: $position, selection: $selected) {
                ForEach(filtered) { stop in
                    Marker("D\(stop.day?.dayNumber ?? 0) \(stop.name)",
                           coordinate: stop.coordinate)
                        .tint(tint(for: stop.day?.city))
                        .tag(stop)
                }
            }
            .safeAreaInset(edge: .top) {
                Picker("城市", selection: $city) {
                    ForEach(cities, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding()
                .background(.bar)
            }
            .safeAreaInset(edge: .bottom) {
                if let stop = selected {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(stop.name).font(.headline)
                            if let day = stop.day {
                                Text("Day \(day.dayNumber) · \(day.city)")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Button("導航") { stop.openInMaps() }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding()
                    .background(.bar)
                }
            }
            .onChange(of: city) { _, _ in
                selected = nil
                position = .automatic
            }
            .navigationTitle("總地圖")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
