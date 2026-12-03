import SwiftData
import Foundation

private struct S {
    let name: String
    let lat: Double
    let lon: Double
    var time = ""
    var book = false
}

private struct D {
    let n: Int
    let city: String
    let title: String
    let notes: String
    let stops: [S]
}

enum SeedData {
    /// 第一次啟動(資料庫是空的)時,寫入 30 天行程
    static func insertIfNeeded(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<TripDay>())) ?? 0
        guard count == 0 else { return }

        for d in days {
            let day = TripDay(dayNumber: d.n, city: d.city, title: d.title, notes: d.notes)
            context.insert(day)
            for s in d.stops {
                let stop = Stop(name: s.name, latitude: s.lat, longitude: s.lon,
                                timeText: s.time, needsBooking: s.book)
                stop.day = day
                context.insert(stop)
            }
        }
        try? context.save()
    }

    private static let mel = "墨爾本"
    private static let syd = "雪梨"
    private static let bne = "布里斯本"

    // 座標為大略位置,出發前請以 Apple 地圖搜尋結果為準
    private static let days: [D] = [
        // MARK: 墨爾本 Day 1–9
        D(n: 1, city: mel, title: "抵達與適應",
          notes: "入住後沿亞拉河散步,早點休息調時差。",
          stops: [S(name: "Southbank 河岸", lat: -37.8226, lon: 144.9644, time: "傍晚")]),
        D(n: 2, city: mel, title: "市區地標與巷弄",
          notes: "墨爾本咖啡文化很強,值得多喝幾家。",
          stops: [S(name: "聯邦廣場", lat: -37.8180, lon: 144.9691, time: "上午"),
                  S(name: "Hosier Lane 塗鴉巷", lat: -37.8167, lon: 144.9690, time: "下午")]),
        D(n: 3, city: mel, title: "市集與花園",
          notes: "市集早點去人少。",
          stops: [S(name: "Queen Victoria Market", lat: -37.8076, lon: 144.9568, time: "上午"),
                  S(name: "皇家植物園", lat: -37.8304, lon: 144.9796, time: "下午"),
                  S(name: "戰爭紀念館", lat: -37.8305, lon: 144.9734, time: "傍晚")]),
        D(n: 4, city: mel, title: "文青街區",
          notes: "Fitzroy 逛二手店,Carlton 吃義式料理。",
          stops: [S(name: "Brunswick Street", lat: -37.7990, lon: 144.9780, time: "上午"),
                  S(name: "Lygon Street", lat: -37.8003, lon: 144.9669, time: "下午")]),
        D(n: 5, city: mel, title: "海灘日",
          notes: "傍晚在防波堤有機會看到小企鵝。",
          stops: [S(name: "St Kilda 海灘與碼頭", lat: -37.8676, lon: 144.9740, time: "下午"),
                  S(name: "Luna Park", lat: -37.8675, lon: 144.9763, time: "傍晚")]),
        D(n: 6, city: mel, title: "大洋路一日遊",
          notes: "車程約 12 小時,建議參加一日團。出發前確認集合地點與時間。",
          stops: [S(name: "十二門徒岩", lat: -38.6624, lon: 143.1049, time: "下午", book: true),
                  S(name: "Loch Ard Gorge", lat: -38.6489, lon: 143.0699, time: "下午")]),
        D(n: 7, city: mel, title: "菲利普島",
          notes: "企鵝歸巢遊行建議事先訂票。回程約 2 小時。",
          stops: [S(name: "菲利普島企鵝遊行", lat: -38.5127, lon: 145.1469, time: "傍晚", book: true)]),
        D(n: 8, city: mel, title: "亞拉谷",
          notes: "不喝酒可改去 Dandenong Ranges 搭 Puffing Billy 蒸汽小火車。",
          stops: [S(name: "Healesville 野生動物保護區", lat: -37.6586, lon: 145.5248, time: "上午"),
                  S(name: "Puffing Billy(備案)", lat: -37.9094, lon: 145.3524)]),
        D(n: 9, city: mel, title: "機動日與打包",
          notes: "逛 Brighton 彩色海灘小屋,晚上整理行李。",
          stops: [S(name: "Brighton 彩色小屋", lat: -37.9157, lon: 144.9863, time: "上午")]),

        // MARK: 雪梨 Day 10–19
        D(n: 10, city: syd, title: "飛抵雪梨",
          notes: "上午墨爾本飛雪梨(約 1.5 小時)。傍晚看歌劇院與海港大橋夜景。",
          stops: [S(name: "墨爾本機場", lat: -37.6690, lon: 144.8410, time: "上午", book: true),
                  S(name: "Circular Quay", lat: -33.8614, lon: 151.2108, time: "傍晚"),
                  S(name: "The Rocks", lat: -33.8599, lon: 151.2090, time: "傍晚")]),
        D(n: 11, city: syd, title: "歌劇院與海港大橋",
          notes: "想挑戰可預約 BridgeClimb 爬橋。",
          stops: [S(name: "雪梨歌劇院導覽", lat: -33.8568, lon: 151.2153, time: "上午", book: true),
                  S(name: "皇家植物園", lat: -33.8642, lon: 151.2166, time: "下午"),
                  S(name: "Mrs Macquarie's Chair", lat: -33.8590, lon: 151.2229, time: "傍晚")]),
        D(n: 12, city: syd, title: "Bondi 到 Coogee 海岸步道",
          notes: "約 6 公里,早上出發避開正午烈日。",
          stops: [S(name: "Bondi Beach", lat: -33.8908, lon: 151.2743, time: "上午"),
                  S(name: "Coogee Beach", lat: -33.9210, lon: 151.2578, time: "中午")]),
        D(n: 13, city: syd, title: "曼利與動物園",
          notes: "搭渡輪看海港風景,動物園與曼利二選一。",
          stops: [S(name: "Manly Wharf", lat: -33.8004, lon: 151.2839, time: "上午"),
                  S(name: "Taronga 動物園", lat: -33.8434, lon: 151.2411, time: "下午")]),
        D(n: 14, city: syd, title: "藍山一日遊",
          notes: "可搭火車到 Katoomba,或參加一日團。",
          stops: [S(name: "三姊妹岩 Echo Point", lat: -33.7320, lon: 150.3118, time: "上午"),
                  S(name: "Scenic World", lat: -33.7283, lon: 150.3000, time: "下午")]),
        D(n: 15, city: syd, title: "獵人谷或波特斯蒂芬斯",
          notes: "二選一。獵人谷品酒,波特斯蒂芬斯滑沙與賞海豚。",
          stops: [S(name: "獵人谷", lat: -32.7870, lon: 151.2930, time: "全天"),
                  S(name: "Port Stephens 沙丘(備案)", lat: -32.7870, lon: 152.0900)]),
        D(n: 16, city: syd, title: "市區休閒日",
          notes: "魚市場吃海鮮,下午逛達令港與 Paddington。",
          stops: [S(name: "Sydney Fish Market", lat: -33.8738, lon: 151.1927, time: "上午"),
                  S(name: "達令港", lat: -33.8731, lon: 151.2000, time: "下午"),
                  S(name: "Paddington", lat: -33.8845, lon: 151.2263, time: "傍晚")]),
        D(n: 17, city: syd, title: "南邊海岸",
          notes: "Watsons Bay 吃炸魚薯條。租車可加 Royal National Park。",
          stops: [S(name: "Watsons Bay", lat: -33.8434, lon: 151.2830, time: "上午"),
                  S(name: "The Gap 懸崖", lat: -33.8465, lon: 151.2810, time: "下午"),
                  S(name: "Sea Cliff Bridge(備案)", lat: -34.2447, lon: 150.9795)]),
        D(n: 18, city: syd, title: "機動日",
          notes: "留給下雨備案、補拍照片、補買伴手禮。",
          stops: []),
        D(n: 19, city: syd, title: "自由活動與打包",
          notes: "睡到自然醒,整理行李,準備隔天飛布里斯本。",
          stops: []),

        // MARK: 布里斯本 Day 20–30
        D(n: 20, city: bne, title: "飛抵布里斯本",
          notes: "上午雪梨飛布里斯本(約 1.5 小時)。傍晚搭 CityCat 看日落。",
          stops: [S(name: "雪梨機場", lat: -33.9399, lon: 151.1753, time: "上午", book: true),
                  S(name: "South Bank 公園", lat: -27.4748, lon: 153.0202, time: "傍晚")]),
        D(n: 21, city: bne, title: "市區",
          notes: "夜晚可爬 Story Bridge 看夜景。",
          stops: [S(name: "Howard Smith Wharves", lat: -27.4617, lon: 153.0360, time: "上午"),
                  S(name: "Queen Street Mall", lat: -27.4698, lon: 153.0251, time: "中午"),
                  S(name: "市立植物園", lat: -27.4753, lon: 153.0301, time: "下午"),
                  S(name: "Story Bridge", lat: -27.4636, lon: 153.0356, time: "傍晚")]),
        D(n: 22, city: bne, title: "無尾熊與山頂",
          notes: "部分互動項目需另付費。",
          stops: [S(name: "Lone Pine 無尾熊保護區", lat: -27.5330, lon: 152.9690, time: "上午"),
                  S(name: "Mt Coot-tha 瞭望台", lat: -27.4850, lon: 152.9580, time: "傍晚")]),
        D(n: 23, city: bne, title: "摩頓島",
          notes: "搭渡輪一日往返,體驗滑沙與沙地四驅車。",
          stops: [S(name: "Tangalooma", lat: -27.1835, lon: 153.3733, time: "全天", book: true)]),
        D(n: 24, city: bne, title: "黃金海岸(一)",
          notes: "可住 1 到 2 晚,或當日往返(約 1 小時)。",
          stops: [S(name: "衝浪者天堂", lat: -28.0023, lon: 153.4308, time: "上午"),
                  S(name: "Burleigh Heads", lat: -28.0930, lon: 153.4510, time: "下午")]),
        D(n: 25, city: bne, title: "黃金海岸(二)",
          notes: "二選一:主題樂園,或 Springbrook 看瀑布與雨林。",
          stops: [S(name: "Movie World", lat: -27.9060, lon: 153.3130, time: "全天"),
                  S(name: "Springbrook 國家公園(備案)", lat: -28.2510, lon: 153.2760)]),
        D(n: 26, city: bne, title: "陽光海岸:諾沙",
          notes: "往北約 2 小時車程。下午走國家公園海岸步道。",
          stops: [S(name: "Hastings Street", lat: -26.3880, lon: 153.0930, time: "上午"),
                  S(name: "諾沙國家公園", lat: -26.3790, lon: 153.1000, time: "下午")]),
        D(n: 27, city: bne, title: "澳洲動物園",
          notes: "待一整天看表演與餵食,回程順遊 Mooloolaba。",
          stops: [S(name: "Australia Zoo", lat: -26.8370, lon: 152.9640, time: "全天", book: true),
                  S(name: "Mooloolaba", lat: -26.6810, lon: 153.1190, time: "傍晚")]),
        D(n: 28, city: bne, title: "玻璃屋山或機動",
          notes: "想爬山就去 Glass House Mountains,不然回市區休息。",
          stops: [S(name: "Glass House Mountains", lat: -26.9000, lon: 152.9500, time: "上午")]),
        D(n: 29, city: bne, title: "West End 與購物",
          notes: "逛獨立書店、市集與咖啡館,晚上吃告別晚餐。",
          stops: [S(name: "West End", lat: -27.4810, lon: 153.0130, time: "下午")]),
        D(n: 30, city: bne, title: "返程",
          notes: "國際線建議至少提前 3 小時抵達機場。",
          stops: [S(name: "布里斯本機場", lat: -27.3842, lon: 153.1175, time: "依航班", book: true)])
    ]
}
