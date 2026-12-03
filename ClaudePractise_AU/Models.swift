import SwiftData
import Foundation
import CoreLocation

@Model
final class TripDay {
    var dayNumber: Int
    var city: String
    var title: String
    var notes: String
    var isDone: Bool
    @Relationship(deleteRule: .cascade, inverse: \Stop.day) var stops: [Stop] = []

    init(dayNumber: Int, city: String, title: String,
         notes: String = "", isDone: Bool = false) {
        self.dayNumber = dayNumber
        self.city = city
        self.title = title
        self.notes = notes
        self.isDone = isDone
    }
}

@Model
final class Stop {
    var name: String
    var latitude: Double
    var longitude: Double
    var timeText: String
    var needsBooking: Bool
    var isBooked: Bool
    var reminderDate: Date?     // 提醒時間(手機當地時間的幾點幾分)
    var reminderID: String?     // 本機通知的識別碼,用來取消
    var isVisited: Bool = false      // 已去過
    var isDismissed: Bool = false    // 決定不去了
    var rescheduledFrom: Int?        // 從哪一天改期過來
    var note: String = ""            // 景點備註(預約編號、營業時間等)
    var day: TripDay?

    init(name: String, latitude: Double = 0, longitude: Double = 0,
         timeText: String = "", needsBooking: Bool = false, isBooked: Bool = false) {
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeText = timeText
        self.needsBooking = needsBooking
        self.isBooked = isBooked
    }

    /// 沒有座標的景點(使用者手動新增)不會顯示在地圖上
    var hasCoordinate: Bool { latitude != 0 || longitude != 0 }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

@Model
final class Expense {
    var title: String
    var amount: Double          // 以 currency 欄位的幣別記帳
    var currency: String = "AUD"
    var category: String
    var city: String
    var date: Date

    init(title: String, amount: Double, currency: String = "AUD",
         category: String, city: String, date: Date = .now) {
        self.title = title
        self.amount = amount
        self.currency = currency
        self.category = category
        self.city = city
        self.date = date
    }
}

enum TripCurrency: String, CaseIterable {
    case aud = "AUD"
    case twd = "TWD"

    var label: String {
        switch self {
        case .aud: return "澳幣 AUD"
        case .twd: return "台幣 TWD"
        }
    }
}

enum ExpenseCategory: String, CaseIterable {
    case transport = "交通"
    case lodging = "住宿"
    case food = "餐飲"
    case ticket = "門票"
    case shopping = "購物"
    case other = "其他"
}
