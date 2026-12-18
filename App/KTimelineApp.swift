import SwiftUI

@main
struct KTimelineApp: App {
    var body: some Scene {
        WindowGroup { ClockRoot() }
    }
}

private enum Panel: Identifiable {
    case settings
    case pick
    case venue(Market)
    var id: String {
        switch self {
        case .settings: return "settings"
        case .pick: return "pick"
        case .venue(let item): return item.id
        }
    }
}

private struct ClockRoot: View {
    @AppStorage("language") private var language = "auto"
    @AppStorage("theme") private var theme = "auto"
    @AppStorage("displayZone") private var displayZone = ClockZone.beijing.rawValue
    @AppStorage("favorites") private var favorites = ""
    @State private var selection: Date?
    @State private var panel: Panel?
    @State private var page = 0
    @State private var now = Date()
    @Environment(\.scenePhase) private var phase
    @Environment(\.locale) private var locale
    private var city: ClockZone { ClockZone(rawValue: displayZone) ?? .beijing }
    private var zh: Bool {
        language == "zh" || (language == "auto" && locale.language.languageCode?.identifier == "zh")
    }
    private var scheme: ColorScheme? {
        switch theme {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
    init() {
#if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-kt-testing") {
            let prefs = UserDefaults.standard
            for (arg, key) in [("-kt-language", "language"), ("-kt-theme", "theme")] {
                if let i = args.firstIndex(of: arg), i + 1 < args.count {
                    prefs.set(args[i + 1], forKey: key)
                }
            }
            prefs.set(ClockZone.beijing.rawValue, forKey: "displayZone")
            prefs.set("", forKey: "favorites")
            _selection = State(initialValue: ISO8601DateFormatter().date(from: "2026-12-14T02:00:00Z"))
        }
#endif
    }
    var body: some View {
        TimelineView(.everyMinute) { tick in
            let moment = selection ?? (abs(tick.date.timeIntervalSince(now)) < 60 ? max(now, tick.date) : Date())
            let board = Board(date: moment, zone: city.zone)
            VStack(spacing: 0) {
                surface(board) {
                    ZStack {
                        MarketBoard(board: board, zh: zh, saved: Set(favorites.split(separator: ",").map(String.init)),
                                    selectDate: { selection = $0 }, selectMarket: { panel = .venue($0) })
                            .opacity(page == 0 ? 1 : 0)
                            .allowsHitTesting(page == 0)
                            .accessibilityHidden(page != 0)
                        if page == 1 {
                            Agenda(board: board, zh: zh, live: selection == nil, show: { panel = .venue($0) })
                        } else if page == 2 {
                            ScrollView {
                                FXView(date: board.date, zone: board.zone, zh: zh)
                                    .padding(.bottom, 20)
                            }
                        }
                    }.frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
                }
                VStack(spacing: 0) {
                    Divider()
                    HStack(spacing: 0) {
                        sectionButton(0, zh ? "市场" : "Markets", "chart.bar.xaxis")
                        sectionButton(1, zh ? "日程" : "Agenda", "clock")
                        sectionButton(2, zh ? "外汇" : "FX", "globe")
                    }
                }
                .background(KTColor.surface.ignoresSafeArea(edges: .bottom))
                .layoutPriority(1)
            }
            .sheet(item: $panel) { value in
                switch value {
                case .settings:
                    Preferences(zh: zh, language: $language, theme: $theme)
                case .pick:
                    TimeEditor(initial: moment, zone: city.zone, zh: zh, title: city.title(zh)) {
                        selection = $0
                    }.presentationDetents([.medium, .large])
                case .venue(let market):
                    MarketDetail(market: market, date: moment, zone: city.zone, zh: zh,
                                 favorites: $favorites, live: selection == nil)
                }
            }
        }
        .tint(KTColor.accent)
        .environment(\.locale, Locale(identifier: zh ? "zh_Hans_CN" : "en_US"))
        .preferredColorScheme(scheme)
        .onChange(of: phase) { _, phase in
            if phase == .active { now = Date() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            now = Date()
        }
    }

    private func surface<Content: View>(_ board: Board, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                Brand().layoutPriority(1)
                Spacer(minLength: 0)
                Menu {
                    ForEach(ClockZone.allCases) { item in
                        Button {
                            displayZone = item.rawValue
                        } label: {
                            let label = item.title(zh) + "   " + ClockText.offset(board.date, item.zone)
                            if item == city { Label(label, systemImage: "checkmark") }
                            else { Text(label) }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(city.title(zh)).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
                        Image(systemName: "chevron.down").font(.caption2.bold())
                    }
                }.accessibilityIdentifier("zones")
                Button { panel = .settings } label: {
                    Image(systemName: "slider.horizontal.3").frame(width: 32, height: 40)
                }.foregroundStyle(.secondary).accessibilityLabel(zh ? "设置" : "Settings")
            }
            ZoneClock(board: board, live: selection == nil, zh: zh, edit: { panel = .pick },
                      reset: { now = Date(); selection = nil })
            if selection != nil {
                HStack {
                    Button { selection = board.date.addingTimeInterval(-60) } label: {
                        Image(systemName: "minus.circle").frame(width: 44, height: 32)
                    }.accessibilityLabel(zh ? "减一分钟" : "Minus one minute")
                    Spacer()
                    Text(zh ? "时间预览  ·  每次 1 分钟" : "Preview  ·  1 min steps")
                        .font(.caption.weight(.medium)).foregroundStyle(KTColor.gold)
                    Spacer()
                    Button { selection = board.date.addingTimeInterval(60) } label: {
                        Image(systemName: "plus.circle").frame(width: 44, height: 32)
                    }.accessibilityLabel(zh ? "加一分钟" : "Plus one minute")
                }.background(KTColor.gold.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            }
            content()
        }
        .padding(.horizontal, 18).frame(maxHeight: .infinity, alignment: .top)
        .background(KTColor.background.ignoresSafeArea())
    }

    private func sectionButton(_ index: Int, _ title: String, _ icon: String) -> some View {
        Button { page = index } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold))
                Text(title).font(.caption.weight(.semibold))
            }
            .foregroundStyle(page == index ? KTColor.accent : Color.secondary)
            .frame(maxWidth: .infinity, minHeight: 58)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityIdentifier("section." + String(index))
            .accessibilityAddTraits(page == index ? .isSelected : [])
    }
}

private struct TimeEditor: View {
    @State var initial: Date
    let zone: TimeZone
    let zh: Bool
    let title: String
    let apply: (Date) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker(zh ? "预览时间" : "Preview time", selection: $initial)
                        .datePickerStyle(.wheel).labelsHidden().environment(\.timeZone, zone)
                    Text(ClockText.offset(initial, zone) + "   ·   " + zone.identifier)
                        .font(.footnote).foregroundStyle(.secondary)
                    Text(zh ? "选择时区内的日期和时间，所有市场将同步换算。" :
                            "All markets will use this instant in the selected display zone.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.padding(.horizontal)
            }
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(zh ? "取消" : "Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(zh ? "应用" : "Apply") {
                        apply(Date(timeIntervalSince1970: floor(initial.timeIntervalSince1970 / 60) * 60))
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct Preferences: View {
    let zh: Bool
    @Binding var language: String
    @Binding var theme: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Section(zh ? "语言" : "Language") {
                    Picker(zh ? "语言" : "Language", selection: $language) {
                        Text(zh ? "系统" : "System").tag("auto")
                        Text("中文").tag("zh")
                        Text("English").tag("en")
                    }.pickerStyle(.segmented)
                }
                Section(zh ? "外观" : "Appearance") {
                    Picker(zh ? "外观" : "Appearance", selection: $theme) {
                        Text(zh ? "系统" : "System").tag("auto")
                        Text(zh ? "云白" : "Ivory").tag("light")
                        Text(zh ? "墨蓝" : "Ink").tag("dark")
                    }.pickerStyle(.segmented)
                }
                Section(zh ? "时钟与数据" : "Clock and data") {
                    Text(zh ? "左侧是市场当地时间，右侧是所选时区的下个开收盘时间。金线是所选时刻。点击时钟选择日期，拖动刻度预览，点击实时按钮返回现在。" : "Each row shows the market clock on the left and the next event in your selected zone on the right. Drag the ruler or tap the clock to preview. Tap Go live to return.")
                    Text(zh ? "时钟跟随系统，每秒显示。日历按交易所当地时区计算。≈ 表示按常规时段估算，未核验该日全部假期或合约例外。休市及临时变更以交易所公告为准。" : "Time follows your device. Calendars use exchange time zones. ≈ indicates a regular-hours estimate with incomplete holiday or product coverage. Check official notices for changes and halts.")
                    if let link = URL(string: "https://github.com/Kzggzk/KTimeline-iOS/blob/main/CALENDARS.md") {
                        Link(zh ? "日历来源及覆盖年份" : "Calendar sources and coverage", destination: link)
                    }
                }.font(.subheadline)
                Section(zh ? "更新日志 · 1.0.0" : "Release notes · 1.0.0") {
                    Text(zh ? "期货页新增 2027 夜盘日历。切换时区看节前收盘、节后复市和夜盘恢复，覆盖黄金 AU、原油 SC、铁矿石 I、白糖 SR。" : "New 2027 night calendar in Futures. Switch zones to compare holiday closes, reopenings and the first night back for AU, SC, I and SR.")
                    Text(zh ? "在特别时段卡片点开盘或收盘，对照两地日期。半日市时间待核时暂停倒计时。补入新西兰 2028 年元旦补休。" : "Tap Open or Close to compare dates across zones. Half days awaiting exact hours no longer show a countdown. Added NZX substitute holidays for New Year 2028.")
                    Text(zh ? "股票市场详情新增 90 天假期与特别时段。对照两地日期查看收盘和复市时间。纽交所日历已覆盖至 2028 年。" : "See 90 days of holidays and special hours in equity details. Compare closing and reopening dates across zones. NYSE coverage now runs through 2028.")
                    Text(zh ? "新增 38 个市场、交易日程、七日时段、外汇重叠和桌面小组件。支持夏令时、跨日交易和提前收市。" : "38 market schedules, event countdowns, seven-day sessions, FX overlaps and home screen widgets. Includes DST, overnight trading and early closes.")
                    if let link = URL(string: "https://github.com/Kzggzk/KTimeline-iOS/blob/main/PRIVACY.md") {
                        Link(zh ? "隐私政策与支持" : "Privacy and support", destination: link)
                    }
                }.font(.subheadline)
            }.scrollContentBackground(.hidden).background(KTColor.background)
                .navigationTitle(zh ? "设置" : "Settings").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button(zh ? "完成" : "Done") { dismiss() } }
                }
        }
    }
}
