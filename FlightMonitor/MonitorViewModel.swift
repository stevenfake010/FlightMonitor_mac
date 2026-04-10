import Foundation
import SwiftUI

// MARK: - 单个监控任务
@MainActor
class TaskViewModel: ObservableObject, Identifiable {
    let id: String           // "A" / "B"
    @Published var oriCity   = "上海"
    @Published var desCity   = "北京"
    @Published var mode      = "range"   // "single" | "range"
    @Published var focusDate = Date()
    @Published var startDate = Date()
    @Published var endDate   = Calendar.current.date(byAdding: .day, value: 7, to: Date())!
    @Published var interval  = 60
    @Published var isRunning = false
    @Published var status    = "未监控"
    @Published var dateResults: [DateResult] = []

    private var monitorTask: Task<Void, Never>?
    var onLog: ((LogEntry) -> Void)?

    init(id: String) { self.id = id }

    var dates: [String] {
        if mode == "single" {
            return [formatDate(focusDate)]
        } else {
            return dateRange(from: startDate, to: endDate)
        }
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        status = "监控中..."
        log("▶ 监控启动：\(oriCity) → \(desCity)", level: .info)

        monitorTask = Task {
            var retry = 0
            while !Task.isCancelled {
                log("── 开始新一轮查询 ──", level: .separator)
                do {
                    let found = try await check()
                    retry = 0
                    // 发现有票后自动停止
                    if found {
                        log("✅ 已发现有票，监控自动停止", level: .success)
                        break
                    }
                } catch {
                    retry += 1
                    log("异常(\(retry)): \(error.localizedDescription)", level: .error)
                    if retry >= 5 {
                        log("连续失败5次，停止监控", level: .error)
                        break
                    }
                }
                log("等待 \(interval) 秒...", level: .separator)
                do {
                    // 用 try await 而非 try?，cancel 时正确退出循环
                    try await Task.sleep(nanoseconds: UInt64(interval) * 1_000_000_000)
                } catch {
                    break  // CancellationError → 退出
                }
            }
            await MainActor.run {
                self.isRunning = false
                self.status = "已停止"
                self.monitorTask = nil
            }
        }
    }

    func stop() {
        monitorTask?.cancel()
        monitorTask = nil
        isRunning = false
        status = "已停止"
        log("⏹ 监控已停止", level: .info)
    }

    func checkOnce() {
        Task { try? await check() }
    }

    @discardableResult
    private func check() async throws -> Bool {
        guard let oriCode = CODE_MAP[oriCity],
              let desCode = CODE_MAP[desCity] else {
            log("城市码未找到", level: .error)
            return false
        }
        let ds = dates
        let rawMap = await APIService.shared.queryDateRange(ori: oriCode, des: desCode, dates: ds)

        var results: [DateResult] = []
        var availDates: [String] = []

        for d in ds {
            let qty = rawMap[d]
            let status: TicketStatus
            if qty == "2"      { status = .available;   availDates.append(d) }
            else if qty == "1" { status = .unavailable }
            else               { status = .unknown }
            results.append(DateResult(date: d, status: status))
        }

        await MainActor.run {
            self.dateResults = results
        }

        for r in results {
            switch r.status {
            case .available:    log("  ✅ \(r.date)  有票", level: .success)
            case .unavailable:  log("  ✗  \(r.date)  无票", level: .warning)
            case .unknown:      log("  ?  \(r.date)  未获取", level: .warning)
            case .error(let e): log("  ❌ \(r.date)  \(e)", level: .error)
            }
        }

        if !availDates.isEmpty {
            pushAlert(title: "趣游卡有票！",
                             body: "\(oriCity) → \(desCity)\n\(availDates.joined(separator: "、"))")
            return true   // 告知调用方发现有票
        }
        return false
    }

    private func log(_ msg: String, level: LogLevel) {
        onLog?(LogEntry(msg, level: level, task: id))
    }
}

// MARK: - 扫描结果类型
enum ScanCityResult {
    case bothWay    // 去程 + 回程均有票（金色）
    case outbound   // 仅去程有票（绿色）
    case returnOnly // 仅回程有票（橙红色）
    case none       // 无票
}

// MARK: - 全城市扫描
@MainActor
class ScanViewModel: ObservableObject {
    @Published var oriCity       = "上海"
    @Published var scanDate      = Date()
    @Published var checkReturn   = true   // 是否查回程
    @Published var returnDateUserEdited = false
    @Published var returnDate: Date = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
    @Published var concurrency   = 10
    @Published var isScanning    = false
    @Published var progress      = 0.0
    @Published var progressLabel = "等待扫描..."

    // 分四级结果
    @Published var bothWayCities:   [String] = []   // 去程 + 回程都有票
    @Published var availCities:     [String] = []   // 仅去程有票
    @Published var returnOnlyCities:[String] = []   // 仅回程有票
    @Published var noneCities:      [String] = []   // 无票

    private var scanTask: Task<Void, Never>?

    // 当 scanDate 变化时，若用户未手动修改回程日期，自动设为 scanDate + 1
    func onScanDateChanged() {
        guard !returnDateUserEdited else { return }
        returnDate = Calendar.current.date(byAdding: .day, value: 1, to: scanDate) ?? scanDate
    }

    func start() {
        guard !isScanning else { return }
        isScanning = true
        progress = 0
        bothWayCities    = []
        availCities      = []
        returnOnlyCities = []
        noneCities       = []

        let ori        = oriCity
        let depDate    = formatDate(scanDate)
        let retDate    = formatDate(returnDate)
        let doReturn   = checkReturn
        let oriCode    = CODE_MAP[ori] ?? ori
        let cities     = CITY_NAMES.filter { $0 != ori }
        let total      = cities.count
        progressLabel  = "扫描中... 0/\(total)"

        scanTask = Task {
            await withTaskGroup(of: (String, ScanCityResult).self) { group in
                var launched = 0
                var done     = 0

                func launchNext() {
                    guard launched < cities.count else { return }
                    let city = cities[launched]; launched += 1
                    group.addTask {
                        let desCode = CODE_MAP[city] ?? city
                        // 查去程
                        let outMap   = (try? await APIService.shared.queryFlight(
                            ori: oriCode, des: desCode, depDate: depDate)) ?? [:]
                        let outAvail = outMap[depDate] == "2"

                        if doReturn {
                            // 查回程
                            let retMap   = (try? await APIService.shared.queryFlight(
                                ori: desCode, des: oriCode, depDate: retDate)) ?? [:]
                            let retAvail = retMap[retDate] == "2"

                            if outAvail && retAvail  { return (city, .bothWay) }
                            if outAvail && !retAvail { return (city, .outbound) }
                            if !outAvail && retAvail { return (city, .returnOnly) }
                            return (city, .none)
                        } else {
                            return (city, outAvail ? .outbound : .none)
                        }
                    }
                }

                for _ in 0..<min(concurrency, cities.count) { launchNext() }

                for await (city, result) in group {
                    if Task.isCancelled { break }
                    done += 1
                    let pct = Double(done) / Double(total) * 100
                    await MainActor.run {
                        self.progress = pct
                        self.progressLabel = "扫描中... \(done)/\(total)  \(ori) → 全城市"
                        switch result {
                        case .bothWay:
                            self.bothWayCities.append(city)
                            self.bothWayCities.sort()
                        case .outbound:
                            self.availCities.append(city)
                            self.availCities.sort()
                        case .returnOnly:
                            self.returnOnlyCities.append(city)
                            self.returnOnlyCities.sort()
                        case .none:
                            self.noneCities.append(city)
                            self.noneCities.sort()
                        }
                    }
                    launchNext()
                }
            }

            await MainActor.run {
                self.isScanning = false
                self.progress   = 100
                let both = self.bothWayCities.count
                let out  = self.availCities.count
                let ret  = self.returnOnlyCities.count
                self.progressLabel = "扫描完成：\(both) 往返  \(out) 仅去程  \(ret) 仅回程  \(self.noneCities.count) 无票"
                // 全城市扫描完成不触发推送
            }
        }
    }

    func stop() {
        scanTask?.cancel()
        scanTask = nil
        isScanning    = false
        progressLabel = "已停止"
    }
}

// MARK: - 全局 ViewModel
@MainActor
class AppViewModel: ObservableObject {
    @Published var logs: [LogEntry] = []
    let taskA = TaskViewModel(id: "A")
    let taskB = TaskViewModel(id: "B")
    let scan  = ScanViewModel()

    init() {
        let append: (LogEntry) -> Void = { [weak self] entry in
            DispatchQueue.main.async {
                self?.logs.append(entry)
                if (self?.logs.count ?? 0) > 500 {
                    self?.logs.removeFirst(100)
                }
            }
        }
        taskA.onLog = append
        taskB.onLog = append
        logs.append(LogEntry("✅ 程序启动完成，请配置参数后点击启动", level: .info))
    }

    func clearLogs() { logs.removeAll() }
}
