import Foundation

// MARK: - API 常量
enum API {
    static let url = "https://ecskgateway.ceair.com/openApi/redeemable/queryRedeemableDetailNew"
    static let productCode  = "YRDCCN1025"
    static let channelCode  = "Nzg2MA=="
    static let salesChannel = "Nzg2MA=="
    static let routeType    = "OW"
    static let indexNo      = "1"

    static var headers: [String: String] {
        [
            "Accept":          "*/*",
            "Accept-Language": "zh-CN,zh;q=0.9",
            "Cache-Control":   "no-cache",
            "Content-Type":    "application/json",
            "Origin":          "https://ecactivity.ceair.com",
            "Pragma":          "no-cache",
            "Referer":         "https://ecactivity.ceair.com/",
            "Sec-Fetch-Dest":  "empty",
            "Sec-Fetch-Mode":  "cors",
            "Sec-Fetch-Site":  "same-site",
            "User-Agent":      "Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1",
        ]
    }
}

// MARK: - 日期查询结果
enum TicketStatus: Equatable {
    case available    // "2"
    case unavailable  // "1"
    case unknown      // 未获取到
    case error(String)

    var label: String {
        switch self {
        case .available:    return "有票"
        case .unavailable:  return "无票"
        case .unknown:      return "未知"
        case .error(let e): return "错误: \(e)"
        }
    }
}

struct DateResult: Identifiable {
    let id = UUID()
    let date: String
    var status: TicketStatus
}

// MARK: - 日志条目
enum LogLevel { case info, success, warning, error, separator }

struct LogEntry: Identifiable {
    let id = UUID()
    let time: String
    let message: String
    let level: LogLevel
    let task: String?  // "A" / "B" / nil

    init(_ message: String, level: LogLevel = .info, task: String? = nil) {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm:ss"
        self.time    = fmt.string(from: Date())
        self.message = message
        self.level   = level
        self.task    = task
    }
}

// MARK: - 城市码表（从原 exe 完整提取）
let CITY_CODE_MAP: [(name: String, code: String)] = [
    ("北京","BJS"),("上海","SHA"),("天津","TSN"),("重庆","CKG"),
    ("万州","WXN"),("黔江","JIQ"),("石家庄","SJW"),("张家口","ZQZ"),
    ("邯郸","HDG"),("秦皇岛","BPE"),("唐山","TVS"),("邢台","XNT"),
    ("太原","TYN"),("吕梁","LLV"),("长治","CIH"),("大同","DAT"),
    ("运城","YCU"),("朔州","SZH"),("忻州","WUT"),("临汾","LFQ"),
    ("呼和浩特","HET"),("包头","BAV"),("鄂尔多斯","DSN"),("赤峰","CIF"),
    ("通辽","TGO"),("乌兰浩特","HLH"),("呼伦贝尔","HLD"),("满洲里","NZH"),
    ("锡林浩特","XIL"),("二连浩特","ERL"),("阿尔山","YIE"),("乌海","WUA"),
    ("巴彦淖尔","RLK"),("阿拉善左旗","AXF"),("阿拉善右旗","RHT"),
    ("额济纳旗","EJN"),("乌兰察布","UCB"),("林西","LXI"),
    ("沈阳","SHE"),("大连","DLC"),("鞍山","AOG"),("朝阳","CHG"),
    ("丹东","DDG"),("锦州","JNZ"),("长海","CNI"),("营口","YKH"),
    ("兴城","XEN"),("长春","CGQ"),("延边","YNJ"),("白山","NBS"),
    ("通化","TNH"),("松原","YSQ"),("白城","DBC"),("哈尔滨","HRB"),
    ("齐齐哈尔","NDG"),("牡丹江","MDG"),("佳木斯","JMU"),("大庆","DQA"),
    ("伊春","LDS"),("黑河","HEK"),("漠河","OHE"),("鸡西","JXA"),
    ("大兴安岭","JGD"),("五大连池","DTU"),("依兰","YLN"),
    ("南京","NKG"),("无锡","WUX"),("常州","CZX"),("南通","NTG"),
    ("盐城","YNZ"),("徐州","XUZ"),("连云港","LYG"),("淮安","HIA"),
    ("扬州","YTY"),("苏州","SZV"),("昆山","KVN"),("张家港","CJK"),
    ("杭州","HGH"),("宁波","NGB"),("温州","WNZ"),("舟山","HSN"),
    ("台州","HYN"),("衢州","JUZ"),("金华","YIW"),("嘉兴","JXS"),
    ("丽水","LIJ"),("合肥","HFE"),("黄山","TXN"),("阜阳","FUG"),
    ("安庆","AQG"),("池州","JUH"),("芜湖","WHU"),
    ("福州","FOC"),("厦门","XMN"),("泉州","JJN"),("武夷山","WUS"),
    ("龙岩","LCX"),("三明","SQJ"),("南昌","KHN"),("赣州","KOW"),
    ("吉安","JGS"),("宜春","YIC"),("景德镇","JDZ"),("九江","JIU"),
    ("上饶","SQD"),("抚州","FDG"),
    ("济南","TNA"),("青岛","TAO"),("烟台","YNT"),("威海","WEH"),
    ("临沂","LYI"),("济宁","JNG"),("东营","DOY"),("潍坊","WEF"),
    ("日照","RIZ"),("菏泽","HZA"),
    ("郑州","CGO"),("洛阳","LYA"),("南阳","NNY"),("信阳","XAI"),
    ("武汉","WUH"),("宜昌","YIH"),("恩施","ENH"),("襄阳","XFN"),
    ("荆州","SHS"),("十堰","WDS"),("神农架","HPG"),("鄂州","EHU"),
    ("长沙","CSX"),("张家界","DYG"),("常德","CGD"),("怀化","HJJ"),
    ("永州","LLF"),("郴州","LQP"),("衡阳","HNY"),("邵阳","WGN"),
    ("岳阳","YYA"),("湘西自治州","DXJ"),
    ("广州","CAN"),("深圳","SZX"),("珠海","ZUH"),("揭阳","SWA"),
    ("湛江","ZHA"),("梅州","MXZ"),("惠州","HUZ"),("佛山","FUO"),
    ("韶关","HSC"),("东莞","DGM"),
    ("南宁","NNG"),("桂林","KWL"),("柳州","LZH"),("北海","BHY"),
    ("梧州","WUZ"),("百色","AEB"),("玉林","YLX"),
    ("海口","HAK"),("三亚","SYX"),("琼海","BAR"),
    ("成都","CTU"),("绵阳","MIG"),("西昌","XIC"),("泸州","LZO"),
    ("宜宾","YBP"),("南充","NAO"),("达州","DZH"),("广元","GYS"),
    ("攀枝花","PZI"),("康定","KGT"),("九寨沟","JZH"),("稻城","DCY"),
    ("遂宁","SUN"),("巴中","BZX"),("广汉","GHN"),("阆中","LZG"),("巫山","WSK"),
    ("贵阳","KWE"),("遵义","ZYI"),("铜仁","TEN"),("黔西南","ACX"),
    ("安顺","AVA"),("毕节","BFJ"),("黎平","HZH"),("黔东南","KJH"),
    ("黔南","LLB"),("六盘水","LPF"),
    ("昆明","KMG"),("丽江","LJG"),("西双版纳","JHG"),("大理","DLU"),
    ("迪庆","DIG"),("保山","BSD"),("德宏","LUM"),("文山","WNH"),
    ("普洱","SYM"),("昭通","ZAT"),("临沧","LNJ"),("腾冲","TCZ"),
    ("澜沧","JMJ"),("沧源","CWJ"),("宁蒗","NLH"),("元谋","YUA"),
    ("拉萨","LXA"),("昌都","BPX"),("林芝","LZY"),("阿里","NGQ"),("日喀则","RKZ"),
    ("西安","SIA"),("榆林","UYN"),("汉中","HZG"),("安康","AKA"),("延安","ENY"),
    ("兰州","LHW"),("敦煌","DNH"),("嘉峪关","JGN"),("庆阳","IQN"),
    ("天水","THQ"),("张掖","YZY"),("金昌","JIC"),("甘南","GXH"),("陇南","LNL"),
    ("西宁","XNN"),("格尔木","GOQ"),("玉树","YUS"),("德令哈","HXD"),
    ("果洛","GMQ"),("祁连","HBQ"),
    ("银川","INC"),("中卫","ZHY"),("固原","GYU"),
    ("乌鲁木齐","URC"),("喀什","KHG"),("和田","HTN"),("阿克苏","AKU"),
    ("库尔勒","KRL"),("伊宁","YIN"),("克拉玛依","KRY"),("塔城","TCG"),
    ("阿勒泰","AAT"),("哈密","HMI"),("吐鲁番","TLQ"),("博尔塔拉","BPL"),
    ("富蕴","FYN"),("且末","IQM"),("布尔津","KJI"),("库车","KCA"),
    ("新源","NLT"),("莎车","QSZ"),("石河子","SHF"),("鄯善","SXJ"),
    ("图木舒克","TWC"),("于田","YTW"),("昭苏","ZFL"),("花土沟","HTT"),
]

let CITY_NAMES = CITY_CODE_MAP.map(\.name)
let CODE_MAP   = Dictionary(uniqueKeysWithValues: CITY_CODE_MAP.map { ($0.name, $0.code) })
