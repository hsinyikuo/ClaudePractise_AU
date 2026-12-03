import Foundation

/// 匯率來源:ExchangeRate-API 公開端點(免金鑰、每日更新一次、需標註來源)
enum RateService {
    private struct Response: Decodable {
        let result: String
        let rates: [String: Double]
    }

    enum RateError: Error { case unavailable }

    /// 回傳「1 單位 base 等於多少 target」
    static func fetch(base: String, target: String) async throws -> Double {
        guard let url = URL(string: "https://open.er-api.com/v6/latest/\(base)") else {
            throw RateError.unavailable
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw RateError.unavailable
        }
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        guard decoded.result == "success", let rate = decoded.rates[target], rate > 0 else {
            throw RateError.unavailable
        }
        return rate
    }

    /// 抓取 AUD→TWD 並寫入 UserDefaults(畫面上的 @AppStorage 會自動更新)
    @discardableResult
    static func refreshStoredRate() async -> Bool {
        guard let rate = try? await fetch(base: "AUD", target: "TWD") else { return false }
        UserDefaults.standard.set(rate, forKey: "audToTwd")
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "rateUpdatedAt")
        return true
    }

    /// 沒有匯率,或距離上次更新超過 12 小時
    static var needsRefresh: Bool {
        let rate = UserDefaults.standard.double(forKey: "audToTwd")
        let updated = UserDefaults.standard.double(forKey: "rateUpdatedAt")
        return rate <= 0 || updated == 0 || Date().timeIntervalSince1970 - updated > 12 * 3600
    }
}
