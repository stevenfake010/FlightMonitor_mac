import SwiftUI
import WebKit

// MARK: - 颜色系统
extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        self.init(
            red:   Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >>  8) & 0xFF) / 255,
            blue:  Double( rgb        & 0xFF) / 255
        )
    }

    // 语义色
    static let appBg       = Color(hex: "#F4F4F6")   // 页面底色（极淡灰）
    static let cardBg      = Color.white.opacity(0.7) // 卡片底色（毛玻璃白）
    static let sidebarBg   = Color.white.opacity(0.6) // 侧边栏
    static let topBarBg    = Color.white.opacity(0.4) // 顶栏
    static let textPri     = Color(hex: "#1C1C1E")
    static let textSec     = Color(hex: "#8E8E93")
    static let textTer     = Color(hex: "#AEAEB2")
    static let divider     = Color.black.opacity(0.04)
    static let success     = Color(hex: "#28A745")
    static let successBg   = Color(hex: "#28A745").opacity(0.08)
    static let fieldBg     = Color.black.opacity(0.04)
}

// MARK: - AppTab
enum AppTab: String, CaseIterable {
    case monitor = "实时监控"
    case scan    = "全城市扫描"
    case settings = "推送设置"

    var icon: String {
        switch self {
        case .monitor:  return "antenna.radiowaves.left.and.right"
        case .scan:     return "globe.asia.australia"
        case .settings: return "bell"
        }
    }
}

// MARK: - 根视图
struct ContentView: View {
    @StateObject var vm = AppViewModel()
    @State private var selectedTab: AppTab = .monitor

    var body: some View {
        ZStack {
            // 极淡背景底色
            Color.appBg.ignoresSafeArea()

            // 极淡光晕（模拟 HTML 版的 radial-gradient blob）
            GeometryReader { geo in
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: "#C8D2FF").opacity(0.25), .clear],
                            center: .center, startRadius: 0, endRadius: 300)
                    )
                    .frame(width: 600, height: 600)
                    .offset(x: -150, y: -200)
                    .blur(radius: 40)
                    .allowsHitTesting(false)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: "#D2C8FF").opacity(0.15), .clear],
                            center: .center, startRadius: 0, endRadius: 250)
                    )
                    .frame(width: 500, height: 500)
                    .offset(x: geo.size.width - 100, y: geo.size.height - 100)
                    .blur(radius: 40)
                    .allowsHitTesting(false)
            }

            HStack(spacing: 0) {
                SidebarView(selected: $selectedTab)
                    .frame(width: 210)

                Rectangle()
                    .fill(Color.white.opacity(0.6))
                    .frame(width: 1)

                // 右侧内容
                Group {
                    switch selectedTab {
                    case .monitor:  MonitorTab(vm: vm)
                    case .scan:     ScanTab(vm: vm.scan)
                    case .settings: SettingsPlaceholder()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 1060, minHeight: 700)
    }
}

// MARK: - 侧边栏
struct SidebarView: View {
    @Binding var selected: AppTab

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 品牌区
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(Color.black.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9)
                                .stroke(Color.black.opacity(0.06), lineWidth: 1)
                        )
                    Text("✈").font(.system(size: 16))
                }
                .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 1) {
                    Text("趣游卡监控")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.textPri)
                    Text("东方航空")
                        .font(.system(size: 10))
                        .foregroundColor(.textTer)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .padding(.bottom, 28)

            // 导航标签
            Text("功能")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(Color(hex: "#C7C7CC"))
                .tracking(0.6)
                .padding(.horizontal, 18)
                .padding(.bottom, 6)

            ForEach(AppTab.allCases, id: \.self) { tab in
                SidebarNavItem(tab: tab, selected: $selected)
            }

            Spacer()

            // 底部状态
            HStack(spacing: 6) {
                Circle()
                    .fill(Color(hex: "#34C759"))
                    .frame(width: 6, height: 6)
                Text("服务正常")
                    .font(.system(size: 10))
                    .foregroundColor(.textTer)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
        .background(
            // 毛玻璃侧边栏
            ZStack {
                Color.white.opacity(0.55)
            }
        )
    }
}

struct SidebarNavItem: View {
    let tab: AppTab
    @Binding var selected: AppTab
    @State private var hovered = false

    var isSelected: Bool { selected == tab }

    var body: some View {
        Button(action: { selected = tab }) {
            HStack(spacing: 9) {
                Image(systemName: tab.icon)
                    .font(.system(size: 13))
                    .foregroundColor(isSelected ? .textPri : .textSec)
                    .frame(width: 18)
                Text(tab.rawValue)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .textPri : .textSec)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                Group {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.85))
                            .shadow(color: .black.opacity(0.07), radius: 6, x: 0, y: 2)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.white.opacity(0.9), lineWidth: 1)
                            )
                    } else if hovered {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.4))
                    }
                }
            )
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

// MARK: - 页面 Header
struct PageHeader: View {
    let title: String
    let subtitle: String
    let trailing: AnyView

    init(title: String, subtitle: String, @ViewBuilder trailing: () -> some View) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = AnyView(trailing())
    }

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.textPri)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.textTer)
            }
            Spacer()
            trailing
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.4))
        .overlay(Rectangle().fill(Color.white.opacity(0.6)).frame(height: 1), alignment: .bottom)
    }
}

// MARK: - 通用按钮
struct AppButton: View {
    let title: String
    let icon: String
    let style: ButtonStyle_
    let action: () -> Void

    enum ButtonStyle_ { case dark, light, danger }

    var fg: Color {
        switch style {
        case .dark, .danger: return .white
        case .light: return Color(hex: "#3C3C43")
        }
    }
    var bg: Color {
        switch style {
        case .dark:   return Color(hex: "#1C1C1E")
        case .light:  return Color.white.opacity(0.8)
        case .danger: return Color(hex: "#EF4444")
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 11))
                Text(title).font(.system(size: 11, weight: .semibold))
            }
            .foregroundColor(fg)
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .background(bg)
            .cornerRadius(8)
            .shadow(color: .black.opacity(style == .dark ? 0.15 : 0.06),
                    radius: style == .dark ? 8 : 4, x: 0, y: 2)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.black.opacity(style == .light ? 0.07 : 0), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 监控 Tab
struct MonitorTab: View {
    @ObservedObject var vm: AppViewModel

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "实时监控", subtitle: "设置航线和日期，自动轮询库存，有票立即通知") {
                HStack(spacing: 8) {
                    AppButton(title: "手动查询", icon: "arrow.clockwise",
                              style: .light) {
                        vm.taskA.checkOnce(); vm.taskB.checkOnce()
                    }
                    AppButton(title: "启动全部", icon: "play.fill",
                              style: .dark) {
                        vm.taskA.start(); vm.taskB.start()
                    }
                }
            }

            ScrollView {
                VStack(spacing: 14) {
                    HStack(alignment: .top, spacing: 14) {
                        TaskCard(task: vm.taskA)
                        TaskCard(task: vm.taskB)
                    }
                    LogCard(logs: vm.logs, onClear: { vm.clearLogs() })
                }
                .padding(20)
            }
        }
    }
}

// MARK: - 任务卡片
struct TaskCard: View {
    @ObservedObject var task: TaskViewModel

    var body: some View {
        VStack(spacing: 0) {
            // 卡片头
            HStack {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.black.opacity(0.06))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
                            )
                        Text(task.id)
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(Color(hex: "#3C3C43"))
                    }
                    .frame(width: 24, height: 24)

                    Text("监控任务 \(task.id)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.textPri)
                }
                Spacer()
                StatusBadge(running: task.isRunning, label: task.status)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.5))

            Rectangle().fill(Color.divider).frame(height: 1)

            // 表单
            Group {
                FormRow(label: "出发") { CityMenu(selection: $task.oriCity) }
                FormRow(label: "到达") { CityMenu(selection: $task.desCity) }
                FormRow(label: "模式") {
                    Picker("", selection: $task.mode) {
                        Text("指定日期").tag("single")
                        Text("日期范围").tag("range")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                }
                if task.mode == "single" {
                    FormRow(label: "日期") {
                        CompactDatePicker(date: $task.focusDate)
                    }
                } else {
                    FormRow(label: "开始") {
                        CompactDatePicker(date: $task.startDate)
                    }
                    FormRow(label: "结束") {
                        CompactDatePicker(date: $task.endDate)
                    }
                }
                FormRow(label: "间隔") {
                    HStack(spacing: 6) {
                        Text("\(task.interval)s")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.textPri)
                            .frame(width: 36)
                        Stepper("", value: $task.interval, in: 10...3600, step: 10)
                            .labelsHidden()
                    }
                }
            }

            // 日期结果
            if !task.dateResults.isEmpty {
                Rectangle().fill(Color.divider).frame(height: 1)
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(task.dateResults) { r in
                            HStack(spacing: 10) {
                                Image(systemName: r.status == .available
                                      ? "checkmark.circle.fill" : "minus.circle")
                                    .font(.system(size: 11))
                                    .foregroundColor(r.status == .available
                                                     ? .success : Color(hex: "#DEDEDE"))
                                Text(r.date)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(r.status == .available ? .textPri : .textTer)
                                Spacer()
                                if r.status == .available {
                                    Text("有票")
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundColor(.success)
                                        .padding(.horizontal, 7).padding(.vertical, 2)
                                        .background(Color.successBg)
                                        .cornerRadius(4)
                                } else {
                                    Text("无票")
                                        .font(.system(size: 9))
                                        .foregroundColor(Color(hex: "#DEDEDE"))
                                }
                            }
                            .padding(.horizontal, 14).padding(.vertical, 6)
                            .background(r.status == .available
                                        ? Color(hex: "#28A745").opacity(0.03) : .clear)
                            Rectangle().fill(Color.divider).frame(height: 1)
                        }
                    }
                }
                .frame(maxHeight: 140)
            }

            Rectangle().fill(Color.divider).frame(height: 1)

            // 底部按钮
            VStack(spacing: 0) {
                if task.isRunning {
                    Button(action: { task.stop() }) {
                        Text("⏹  停止监控")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color(hex: "#1C1C1E"))
                            .cornerRadius(8)
                            .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 2)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: { task.start() }) {
                        Text("▶  启动监控")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color(hex: "#3C3C43"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.06))
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.5))
        }
        .background(Color.white.opacity(0.7))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 2)
        .shadow(color: .black.opacity(0.03), radius: 3, x: 0, y: 1)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }
}

struct FormRow<C: View>: View {
    let label: String
    let content: C
    init(label: String, @ViewBuilder _ content: () -> C) {
        self.label = label; self.content = content()
    }
    var body: some View {
        HStack(spacing: 0) {
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.textTer)
                .frame(width: 32, alignment: .leading)
                .padding(.leading, 14)
            content
            Spacer()
        }
        .frame(height: 38)
        .overlay(Rectangle().fill(Color.divider).frame(height: 1), alignment: .bottom)
    }
}

struct StatusBadge: View {
    let running: Bool
    let label: String

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(running ? Color(hex: "#34C759") : Color(hex: "#C7C7CC"))
                .frame(width: 5, height: 5)
                .shadow(color: running ? Color(hex: "#34C759").opacity(0.6) : .clear,
                        radius: 3)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(running ? Color(hex: "#28A745") : .textTer)
        }
        .padding(.horizontal, 9).padding(.vertical, 3)
        .background(running
                    ? Color(hex: "#28A745").opacity(0.08)
                    : Color.black.opacity(0.04))
        .cornerRadius(20)
        .overlay(
            Capsule()
                .stroke(running
                        ? Color(hex: "#28A745").opacity(0.2)
                        : Color.black.opacity(0.06), lineWidth: 1)
        )
    }
}

// MARK: - 日志卡片
struct LogCard: View {
    let logs: [LogEntry]
    let onClear: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("运行日志")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.textPri)
                Spacer()
                Button(action: onClear) {
                    Text("清空")
                        .font(.system(size: 11))
                        .foregroundColor(.textTer)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(Color.white.opacity(0.5))

            Rectangle().fill(Color.divider).frame(height: 1)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(logs) { e in
                            LogRow(entry: e).id(e.id)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .frame(height: 160)
                .onChange(of: logs.count) { _ in
                    if let last = logs.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }
        }
        .background(Color.white.opacity(0.65))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }
}

struct LogRow: View {
    let entry: LogEntry

    var msgColor: Color {
        switch entry.level {
        case .success:   return Color(hex: "#28A745")
        case .error:     return Color(hex: "#EF4444")
        case .info:      return Color(hex: "#3C3C43")
        case .warning:   return Color(hex: "#AEAEB2")
        case .separator: return Color(hex: "#DEDEDE")
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(entry.time)
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(Color(hex: "#DEDEDE"))
                .frame(width: 54)

            if let t = entry.task {
                Text(t)
                    .font(.system(size: 8, weight: .black))
                    .foregroundColor(.white)
                    .frame(width: 15, height: 15)
                    .background(t == "A"
                                ? Color(hex: "#3C3C43")
                                : Color(hex: "#8E8E93"))
                    .cornerRadius(3)
            }

            Text(entry.message)
                .font(.system(size: 10))
                .foregroundColor(msgColor)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.horizontal, 14).padding(.vertical, 3)
        .background(entry.level == .success
                    ? Color(hex: "#28A745").opacity(0.03) : .clear)
    }
}

// MARK: - 全城市扫描 Tab
struct ScanTab: View {
    @ObservedObject var vm: ScanViewModel

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "全城市扫描", subtitle: "一键扫描所有目的地，地图可视化显示库存") {
                if vm.isScanning {
                    AppButton(title: "停止扫描", icon: "stop.fill", style: .danger) { vm.stop() }
                } else {
                    AppButton(title: "开始扫描", icon: "play.fill", style: .dark) { vm.start() }
                }
            }

            ScrollView {
                VStack(spacing: 14) {
                    ScanConfigCard(vm: vm)

                    ChinaWebMapView(
                        oriCity: vm.oriCity,
                        bothWayCities: vm.bothWayCities,
                        availCities: vm.availCities,
                        returnOnlyCities: vm.returnOnlyCities
                    )
                    .frame(height: 360)
                    .cornerRadius(14)
                    .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.white.opacity(0.85), lineWidth: 1)
                    )

                    HStack(alignment: .top, spacing: 14) {
                        ScanResultCard(title: "往返均有票",
                                       icon: "arrow.left.arrow.right.circle.fill",
                                       count: vm.bothWayCities.count,
                                       cities: vm.bothWayCities,
                                       color: Color(hex: "#F5A623"))
                        ScanResultCard(title: "仅去程有票",
                                       icon: "airplane.departure",
                                       count: vm.availCities.count,
                                       cities: vm.availCities,
                                       color: Color(hex: "#28A745"))
                        ScanResultCard(title: "仅回程有票",
                                       icon: "airplane.arrival",
                                       count: vm.returnOnlyCities.count,
                                       cities: vm.returnOnlyCities,
                                       color: Color(hex: "#FF6B35"))
                        ScanResultCard(title: "无票目的地",
                                       icon: "xmark.circle",
                                       count: vm.noneCities.count,
                                       cities: vm.noneCities,
                                       color: Color(hex: "#C7C7CC"))
                    }
                }
                .padding(20)
            }
        }
    }
}

struct ScanConfigCard: View {
    @ObservedObject var vm: ScanViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                HStack(spacing: 8) {
                    Text("出发城市").font(.system(size: 11)).foregroundColor(.textTer)
                    CityMenu(selection: $vm.oriCity)
                }
                HStack(spacing: 8) {
                    Text("去程日期").font(.system(size: 11)).foregroundColor(.textTer)
                    CompactDatePicker(date: $vm.scanDate)
                        .onChange(of: vm.scanDate) { _ in vm.onScanDateChanged() }
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 10)

            Rectangle().fill(Color.divider).frame(height: 1)

            HStack(spacing: 16) {
                Toggle("同时查回程", isOn: $vm.checkReturn)
                    .toggleStyle(.switch).controlSize(.small)
                    .font(.system(size: 11)).foregroundColor(.textTer)

                if vm.checkReturn {
                    HStack(spacing: 8) {
                        Text("回程日期").font(.system(size: 11)).foregroundColor(.textTer)
                        CompactDatePicker(date: $vm.returnDate)
                            .onChange(of: vm.returnDate) { _ in vm.returnDateUserEdited = true }
                    }
                    if vm.returnDateUserEdited {
                        Button(action: {
                            vm.returnDateUserEdited = false
                            vm.onScanDateChanged()
                        }) {
                            Text("重置为+1天")
                                .font(.system(size: 10))
                                .foregroundColor(.textTer)
                        }
                        .buttonStyle(.plain)
                    }
                    Text("金色 = 往返均有票")
                        .font(.system(size: 10))
                        .foregroundColor(Color(hex: "#F5A623").opacity(0.8))
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 10)

            if vm.isScanning || vm.progress > 0 {
                Rectangle().fill(Color.divider).frame(height: 1)
                VStack(alignment: .leading, spacing: 5) {
                    Text(vm.progressLabel)
                        .font(.system(size: 10)).foregroundColor(.textTer)
                    ProgressView(value: vm.progress, total: 100)
                        .tint(Color(hex: "#1C1C1E"))
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
        }
        .background(Color.white.opacity(0.7))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }
}

struct ScanResultCard: View {
    let title: String
    let icon: String
    let count: Int
    let cities: [String]
    let color: Color

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: icon).foregroundColor(color).font(.system(size: 12))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.textPri)
                Spacer()
                Text("\(count)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(color)
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .background(color.opacity(0.1)).cornerRadius(20)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(Color.white.opacity(0.5))

            Rectangle().fill(Color.divider).frame(height: 1)

            if cities.isEmpty {
                VStack(spacing: 6) {
                    Text("—").font(.system(size: 20)).foregroundColor(Color(hex: "#DEDEDE"))
                    Text("暂无数据").font(.system(size: 11)).foregroundColor(Color(hex: "#DEDEDE"))
                }
                .frame(maxWidth: .infinity).padding(.vertical, 28)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(cities, id: \.self) { city in
                            HStack(spacing: 8) {
                                Circle().fill(color).frame(width: 4, height: 4)
                                Text(city)
                                    .font(.system(size: 11))
                                    .foregroundColor(.textPri)
                                Spacer()
                            }
                            .padding(.horizontal, 14).padding(.vertical, 7)
                            Rectangle().fill(Color.divider).frame(height: 1)
                        }
                    }
                }
                .frame(maxHeight: 280)
            }
        }
        .background(Color.white.opacity(0.65))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }
}

// MARK: - 推送设置页
struct SettingsPlaceholder: View {
    @ObservedObject var cfg = PushConfig.shared
    @State private var testResult: String = ""
    @State private var testing = false

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "推送设置", subtitle: "配置推送渠道，发现余票时自动通知") {
                EmptyView()
            }

            ScrollView {
                VStack(spacing: 16) {

                    // Mac 通知
                    SettingsCard(title: "Mac 系统通知", icon: "desktopcomputer") {
                        SettingsRow(label: "启用 Mac 弹窗通知") {
                            Toggle("", isOn: $cfg.enableMacNotification)
                                .toggleStyle(.switch).controlSize(.small)
                        }
                        SettingsHint("发现余票时弹出 Mac 系统通知，并播放提示音")
                    }

                    // Server 酱
                    SettingsCard(title: "Server 酱微信推送", icon: "message") {
                        SettingsRow(label: "启用 Server 酱推送") {
                            Toggle("", isOn: $cfg.enableServerChan)
                                .toggleStyle(.switch).controlSize(.small)
                        }

                        if cfg.enableServerChan {
                            SettingsRow(label: "SendKey") {
                                TextField("SCT xxxxxx...", text: $cfg.serverChanKey)
                                    .textFieldStyle(.plain)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.textPri)
                                    .frame(width: 260)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Color.fieldBg)
                                    .cornerRadius(6)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(Color.black.opacity(0.05), lineWidth: 1)
                                    )
                            }

                            // 测试按钮
                            HStack {
                                Spacer()
                                Button(action: testPush) {
                                    HStack(spacing: 5) {
                                        if testing {
                                            ProgressView().controlSize(.small)
                                        } else {
                                            Image(systemName: "paperplane")
                                                .font(.system(size: 11))
                                        }
                                        Text(testing ? "发送中..." : "发送测试消息")
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14).padding(.vertical, 7)
                                    .background(Color(hex: "#1C1C1E"))
                                    .cornerRadius(8)
                                    .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 2)
                                }
                                .buttonStyle(.plain)
                                .disabled(cfg.serverChanKey.isEmpty || testing)
                                .padding(.horizontal, 14).padding(.bottom, 12)
                            }

                            if !testResult.isEmpty {
                                HStack(spacing: 6) {
                                    Image(systemName: testResult.contains("成功")
                                          ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundColor(testResult.contains("成功")
                                                         ? .success : Color(hex: "#EF4444"))
                                        .font(.system(size: 12))
                                    Text(testResult)
                                        .font(.system(size: 11))
                                        .foregroundColor(testResult.contains("成功")
                                                         ? .success : Color(hex: "#EF4444"))
                                }
                                .padding(.horizontal, 14).padding(.bottom, 10)
                            }

                            SettingsHint("在 sct.ftqq.com 注册并关注公众号后获取 SendKey，发现余票时微信会收到通知")
                        }
                    }

                    // 获取 Key 引导
                    if cfg.enableServerChan {
                        SettingsCard(title: "如何获取 SendKey", icon: "questionmark.circle") {
                            VStack(alignment: .leading, spacing: 10) {
                                StepRow(num: "1", text: "访问 sct.ftqq.com，用微信扫码登录")
                                StepRow(num: "2", text: "点击「SendKey」复制你的专属 Key")
                                StepRow(num: "3", text: "关注「方糖」公众号（登录后有引导）")
                                StepRow(num: "4", text: "粘贴 Key 到上方输入框，点击测试")
                            }
                            .padding(.horizontal, 14).padding(.vertical, 10)
                        }
                    }

                }
                .padding(20)
            }
        }
    }

    func testPush() {
        guard !cfg.serverChanKey.isEmpty else { return }
        testing = true
        testResult = ""
        let key = cfg.serverChanKey
        guard let url = URL(string: "https://sctapi.ftqq.com/\(key).send") else {
            testResult = "Key 格式错误"; testing = false; return
        }
        var req = URLRequest(url: url, timeoutInterval: 10)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = "title=趣游卡监控测试&desp=推送配置成功！余票出现时将自动通知你 ✈".data(using: .utf8)
        URLSession.shared.dataTask(with: req) { data, _, error in
            DispatchQueue.main.async {
                self.testing = false
                if let error {
                    self.testResult = "发送失败：\(error.localizedDescription)"
                } else if let data,
                          let resp = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let code = resp["code"] as? Int {
                    self.testResult = code == 0 ? "✓ 发送成功，请查看微信" : "发送失败，code=\(code)"
                } else {
                    self.testResult = "响应解析失败"
                }
            }
        }.resume()
    }
}

struct SettingsCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title; self.icon = icon; self.content = content()
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundColor(.textSec)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.textPri)
                Spacer()
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(Color.white.opacity(0.5))

            Rectangle().fill(Color.divider).frame(height: 1)
            content
        }
        .background(Color.white.opacity(0.65))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 2)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.85), lineWidth: 1))
    }
}

struct SettingsRow<Content: View>: View {
    let label: String; let content: Content
    init(label: String, @ViewBuilder content: () -> Content) {
        self.label = label; self.content = content()
    }
    var body: some View {
        HStack {
            Text(label).font(.system(size: 12)).foregroundColor(.textPri)
            Spacer()
            content
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .overlay(Rectangle().fill(Color.divider).frame(height: 1), alignment: .bottom)
    }
}

struct SettingsHint: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 10))
            .foregroundColor(.textTer)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StepRow: View {
    let num: String; let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(num)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 18, height: 18)
                .background(Color(hex: "#1C1C1E"))
                .cornerRadius(9)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(.textPri)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 自定义日期选择器（弹出日历面板 + ±1天快捷按钮）
struct CompactDatePicker: View {
    @Binding var date: Date
    @State private var showPopover = false
    private let cal = Calendar.current
    private let fmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f
    }()

    var body: some View {
        HStack(spacing: 4) {
            // ← 前一天
            Button(action: { date = cal.date(byAdding: .day, value: -1, to: date) ?? date }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.textSec)
            }
            .buttonStyle(.plain)

            // 日期显示，点击弹出日历
            Button(action: { showPopover.toggle() }) {
                Text(fmt.string(from: date))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.textPri)
                    .frame(width: 84)
                    .padding(.horizontal, 6).padding(.vertical, 4)
                    .background(Color.fieldBg)
                    .cornerRadius(6)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.black.opacity(0.05), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showPopover, arrowEdge: .bottom) {
                CalendarPanel(selected: $date, onPick: { showPopover = false })
            }

            // → 后一天
            Button(action: { date = cal.date(byAdding: .day, value: 1, to: date) ?? date }) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.textSec)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - 日历面板
struct CalendarPanel: View {
    @Binding var selected: Date
    var onPick: () -> Void

    @State private var viewMonth: Date  // 当前展示的月份

    private let cal = Calendar.current
    private let weekdays = ["日","一","二","三","四","五","六"]

    init(selected: Binding<Date>, onPick: @escaping () -> Void) {
        self._selected = selected
        self.onPick = onPick
        // 初始显示选中日期所在月
        let comps = Calendar.current.dateComponents([.year, .month], from: selected.wrappedValue)
        self._viewMonth = State(initialValue: Calendar.current.date(from: comps) ?? selected.wrappedValue)
    }

    // 当月标题
    private var monthTitle: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy年M月"
        return fmt.string(from: viewMonth)
    }

    // 当月所有格子（nil = 空白占位）
    private var days: [Date?] {
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: viewMonth))!
        let weekday = (cal.component(.weekday, from: startOfMonth) - 1 + 7) % 7 // 0=周日
        let daysInMonth = cal.range(of: .day, in: .month, for: startOfMonth)!.count
        var result: [Date?] = Array(repeating: nil, count: weekday)
        for d in 1...daysInMonth {
            result.append(cal.date(byAdding: .day, value: d - 1, to: startOfMonth))
        }
        // 补齐到整行
        while result.count % 7 != 0 { result.append(nil) }
        return result
    }

    private func isToday(_ d: Date) -> Bool { cal.isDateInToday(d) }
    private func isSelected(_ d: Date) -> Bool { cal.isDate(d, inSameDayAs: selected) }

    var body: some View {
        VStack(spacing: 0) {
            // 月份导航
            HStack {
                Button(action: { viewMonth = cal.date(byAdding: .month, value: -1, to: viewMonth)! }) {
                    Image(systemName: "chevron.left").font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(.plain).foregroundColor(.textSec)

                Spacer()
                Text(monthTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.textPri)
                Spacer()

                Button(action: { viewMonth = cal.date(byAdding: .month, value: 1, to: viewMonth)! }) {
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(.plain).foregroundColor(.textSec)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)

            Divider()

            // 星期行
            HStack(spacing: 0) {
                ForEach(weekdays, id: \.self) { w in
                    Text(w)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.textTer)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 6)

            // 日期格子
            let cols = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
            LazyVGrid(columns: cols, spacing: 2) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        let sel = isSelected(day)
                        let tod = isToday(day)
                        Button(action: {
                            selected = day
                            onPick()
                        }) {
                            Text("\(cal.component(.day, from: day))")
                                .font(.system(size: 12, weight: sel ? .bold : .regular))
                                .foregroundColor(sel ? .white : tod ? Color(hex: "#4F6EF7") : .textPri)
                                .frame(width: 30, height: 28)
                                .background(
                                    sel ? Color(hex: "#1C1C1E") :
                                    tod ? Color(hex: "#4F6EF7").opacity(0.1) : Color.clear
                                )
                                .cornerRadius(7)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(width: 30, height: 28)
                    }
                }
            }
            .padding(.horizontal, 8).padding(.bottom, 10)
        }
        .frame(width: 240)
        .background(Color.white.opacity(0.98))
    }
}

// MARK: - 城市菜单
struct CityMenu: View {
    @Binding var selection: String

    var body: some View {
        Menu {
            ForEach(CITY_NAMES.prefix(80), id: \.self) { city in
                Button(city) { selection = city }
            }
        } label: {
            HStack(spacing: 4) {
                Text(selection)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.textPri)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(.textTer)
            }
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Color.fieldBg)
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.black.opacity(0.04), lineWidth: 1)
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }
}

// MARK: - SVG 中国地图
struct ChinaWebMapView: NSViewRepresentable {
    let oriCity: String
    let bothWayCities: [String]
    let availCities: [String]
    var returnOnlyCities: [String] = []

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = true
        config.defaultWebpagePreferences = prefs
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.setValue(false, forKey: "drawsBackground")
        if let url = Bundle.main.url(forResource: "china_map", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        let both   = bothWayCities.map    { "\"\($0)\"" }.joined(separator: ",")
        let avail  = availCities.map      { "\"\($0)\"" }.joined(separator: ",")
        let retOnly = returnOnlyCities.map { "\"\($0)\"" }.joined(separator: ",")
        let js = "if(typeof updateCities==='function'){updateCities(\"\(oriCity)\",[\(both)],[\(avail)],[\(retOnly)])}"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }
}
