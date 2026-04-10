import Foundation

// MARK: - API 响应结构
struct FlightResponse: Codable {
    let success: Bool?
    let code: Int?
    let msg: String?
    let data: FlightData?
}

struct FlightData: Codable {
    let redeemableDetailMap: [String: String]?
}

// MARK: - API 服务
actor APIService {
    static let shared = APIService()

    /// 查询单次航班库存，返回 redeemableDetailMap
    func queryFlight(ori: String, des: String, depDate: String) async throws -> [String: String] {
        guard let url = URL(string: API.url) else { throw URLError(.badURL) }

        let body: [String: String] = [
            "oriCityCode":  ori,
            "desCityCode":  des,
            "depDate":      depDate,
            "channelCode":  API.channelCode,
            "salesChannel": API.salesChannel,
            "productCode":  API.productCode,
            "routeType":    API.routeType,
            "indexNo":      API.indexNo,
        ]

        var req = URLRequest(url: url, timeoutInterval: 12)
        req.httpMethod = "POST"
        req.httpBody   = try JSONEncoder().encode(body)
        API.headers.forEach { req.setValue($1, forHTTPHeaderField: $0) }

        let (data, _) = try await URLSession.shared.data(for: req)
        let resp = try JSONDecoder().decode(FlightResponse.self, from: data)
        return resp.data?.redeemableDetailMap ?? [:]
    }

    /// 批量查询日期范围（每7天一次请求）
    func queryDateRange(ori: String, des: String, dates: [String]) async -> [String: String] {
        var result: [String: String] = [:]
        let dateSet = Set(dates)
        var i = 0
        while i < dates.count {
            let depDate = dates[i]
            if let map = try? await queryFlight(ori: ori, des: des, depDate: depDate) {
                for (d, qty) in map where dateSet.contains(d) {
                    result[d] = qty
                }
            }
            i += 7
        }
        return result
    }
}

// MARK: - 日期工具
func dateRange(from start: Date, to end: Date) -> [String] {
    let fmt = DateFormatter()
    fmt.dateFormat = "yyyy-MM-dd"
    var dates: [String] = []
    var cur = start
    let cal = Calendar.current
    while cur <= end {
        dates.append(fmt.string(from: cur))
        cur = cal.date(byAdding: .day, value: 1, to: cur)!
    }
    return dates
}

func formatDate(_ date: Date) -> String {
    let fmt = DateFormatter()
    fmt.dateFormat = "yyyy-MM-dd"
    return fmt.string(from: date)
}

// MARK: - 系统通知（Mac 弹窗）
func sendNotification(title: String, body: String) {
    let script = """
    display notification "\(body.replacingOccurrences(of: "\"", with: "'"))" \
    with title "\(title.replacingOccurrences(of: "\"", with: "'"))" \
    sound name "Glass"
    """
    let proc = Process()
    proc.launchPath = "/usr/bin/osascript"
    proc.arguments  = ["-e", script]
    try? proc.run()
}

// MARK: - Server 酱推送
func sendServerChan(title: String, body: String) {
    let key = PushConfig.shared.serverChanKey
    guard !key.isEmpty else { return }

    // Server 酱 Turbo 接口：https://sctapi.ftqq.com/{key}.send
    guard let url = URL(string: "https://sctapi.ftqq.com/\(key).send") else { return }

    var req = URLRequest(url: url, timeoutInterval: 10)
    req.httpMethod = "POST"
    req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

    let desp = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
    let t    = title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
    req.httpBody = "title=\(t)&desp=\(desp)".data(using: .utf8)

    URLSession.shared.dataTask(with: req) { data, _, _ in
        if let data, let resp = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let code = resp["code"] as? Int ?? -1
            if code == 0 {
                print("[ServerChan] 推送成功")
            } else {
                print("[ServerChan] 推送失败: \(resp)")
            }
        }
    }.resume()
}

// MARK: - 推送配置（单例，持久化到 UserDefaults）
class PushConfig: ObservableObject {
    static let shared = PushConfig()

    @Published var serverChanKey: String {
        didSet { UserDefaults.standard.set(serverChanKey, forKey: "serverChanKey") }
    }
    @Published var enableServerChan: Bool {
        didSet { UserDefaults.standard.set(enableServerChan, forKey: "enableServerChan") }
    }
    @Published var enableMacNotification: Bool {
        didSet { UserDefaults.standard.set(enableMacNotification, forKey: "enableMacNotification") }
    }

    private init() {
        self.serverChanKey         = UserDefaults.standard.string(forKey: "serverChanKey") ?? ""
        self.enableServerChan      = UserDefaults.standard.bool(forKey: "enableServerChan")
        self.enableMacNotification = UserDefaults.standard.value(forKey: "enableMacNotification") as? Bool ?? true
    }
}

// MARK: - 统一推送入口（所有地方都调这个）
func pushAlert(title: String, body: String) {
    let cfg = PushConfig.shared
    if cfg.enableMacNotification {
        sendNotification(title: title, body: body)
    }
    if cfg.enableServerChan {
        sendServerChan(title: title, body: body)
    }
}
