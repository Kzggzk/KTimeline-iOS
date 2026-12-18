import SwiftUI

enum Category: String, CaseIterable, Identifiable {
    case all, stocks, digital, futures, starred
    var id: String { rawValue }
    func name(_ zh: Bool) -> String {
        switch self {
        case .all: return zh ? "全部" : "All"
        case .stocks: return zh ? "股票" : "Stocks"
        case .digital: return zh ? "加密" : "Crypto"
        case .futures: return zh ? "期货" : "Futures"
        case .starred: return zh ? "自选" : "Saved"
        }
    }
}

struct MarketBoard: View {
    let board: Board
    let zh: Bool
    let saved: Set<String>
    let selectDate: (Date) -> Void
    let selectMarket: (Market) -> Void
    @State private var category: Category = .all
    @State private var openOnly = false
    @State private var search = false
    @State private var showNights = false
    @State private var query = ""
    private var rows: [MarketLine] {
        board.lines.filter { row in
            let item = row.market
            if openOnly && row.status.state != .open { return false }
            if search && query.isEmpty == false {
                let keywords = [item.id, item.zh, item.en, item.noteZH, item.noteEN].joined(separator: " ")
                if keywords.localizedCaseInsensitiveContains(query) == false { return false }
            }
            switch category {
            case .all: return true
            case .starred: return saved.contains(row.id)
            default: return item.group.rawValue == category.rawValue
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 2) {
                ForEach(Category.allCases) { item in
                    Button {
                        category = item
                    } label: {
                        Text(item.name(zh)).font(.subheadline.weight(.semibold))
                            .lineLimit(1).minimumScaleFactor(0.68)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .foregroundStyle(item == category ? KTColor.accent : Color.secondary)
                            .background(item == category ? KTColor.accent.opacity(0.13) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 9))
                    }.buttonStyle(.plain).accessibilityIdentifier("filter." + item.rawValue)
                        .accessibilityAddTraits(category == item ? .isSelected : [])
                }
            }.padding(3).background(KTColor.surface, in: RoundedRectangle(cornerRadius: 12))
            HStack(spacing: 12) {
                if search {
                    TextField(zh ? "市场或代码" : "Market or symbol", text: $query)
                        .textFieldStyle(.plain).autocorrectionDisabled().font(.subheadline)
                } else {
                    Text(zh ? "\(rows.count) 个市场" : (rows.count == 1 ? "1 market" : "\(rows.count) markets"))
                        .foregroundStyle(.secondary).font(.caption)
                    Spacer(minLength: 0)
                    if category == .futures {
                        Button { showNights = true } label: {
                            ViewThatFits(in: .horizontal) {
                                Label(zh ? "夜盘日历" : "Night breaks", systemImage: "moon.stars")
                                    .font(.caption.bold()).fixedSize()
                                Image(systemName: "moon.stars").frame(minWidth: 36)
                            }
                            .frame(minHeight: 44)
                        }
                        .accessibilityLabel(zh ? "夜盘日历" : "Night breaks")
                        .accessibilityIdentifier("futures.nights")
                    }
                }
                Button {
                    openOnly.toggle()
                } label: {
                    Label(zh ? "只看开市" : "Open only",
                          systemImage: openOnly ? "checkmark.circle.fill" : "circle")
                        .font(.caption.weight(.semibold)).lineLimit(1).fixedSize()
                        .foregroundStyle(openOnly ? KTColor.accent : Color.secondary)
                }
                Button {
                    search.toggle()
                    if search == false { query = "" }
                } label: {
                    Image(systemName: search ? "xmark.circle.fill" : "magnifyingglass")
                        .font(.body).frame(width: 36, height: 42).foregroundStyle(.primary)
                }.accessibilityLabel(zh ? "搜索" : "Search")
            }
            TimeRuler(board: board, zh: zh, select: selectDate)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if rows.isEmpty {
                        ContentUnavailableView {
                            Label(zh ? "没有符合条件的市场" : "No markets to show", systemImage: "scope")
                        } description: {
                            Text(zh ? "可在市场详情中点星号收藏，或调整筛选条件。" :
                                 "Save a market from its detail page or change your filters.")
                        }
                    }
                    ForEach(rows) { line in
                        Button { selectMarket(line.market) } label: {
                            MarketStrip(line: line, board: board, zh: zh, favorite: saved.contains(line.id))
                        }.buttonStyle(.plain).accessibilityIdentifier("market." + line.id)
                        Divider().overlay(KTColor.line)
                    }
                    Text(zh ? "实条为常规交易，蓝条为夜盘，浅条为美股盘前盘后参考。≈ 表示节假日或合约安排待核实。点击时钟选日期，拖动刻度预览。" :
                         "Solid bars show regular hours, blue marks overnight sessions, and faint bars indicate indicative US extended hours. ≈ denotes estimates. Tap the clock to pick a date or drag the ruler.")
                        .font(.footnote).foregroundStyle(.secondary).padding(.vertical, 18)
                }
            }.id(category).scrollDismissesKeyboard(.interactively)
        }
        .sheet(isPresented: $showNights) {
            NightCalendar(zh: zh, display: board.zone)
        }
    }
}

private struct TimeRuler: View {
    let board: Board
    let zh: Bool
    let select: (Date) -> Void
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let hours = Int(board.day.duration / 3600)
            ZStack(alignment: .topLeading) {
                ForEach(0...hours, id: \.self) { i in
                    let x = width * CGFloat(i) / CGFloat(hours)
                    let tick = board.day.start.addingTimeInterval(Double(i) * 3600)
                    let hour = ClockText.parts(tick, board.zone).hour ?? 0
                    let major = (hour % 4 == 0 || i == hours)
                    Rectangle().fill(Color.secondary.opacity(major ? 0.65 : 0.25))
                        .frame(width: 1, height: major ? 10 : 5).position(x: x, y: major ? 27 : 29.5)
                    if major {
                        Text(i == hours ? "24" : String(format: "%02d", hour))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary).position(x: max(8, min(x, width - 8)), y: 10)
                    }
                }
                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 11))
                    .foregroundStyle(KTColor.gold).position(x: width * board.selectedFraction, y: 31)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { event in
                let fraction = max(0, min(1, event.location.x / max(1, width)))
                let seconds = min(board.day.duration - 60, (fraction * board.day.duration / 60).rounded() * 60)
                select(board.day.start.addingTimeInterval(seconds))
            })
        }.frame(height: 40)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(zh ? "时间轴，滑动调整一分钟" : "Time cursor, adjust by one minute")
            .accessibilityValue(ClockText.hm(board.date, board.zone))
            .accessibilityAdjustableAction { direction in
                select(board.date.addingTimeInterval(direction == .increment ? 60 : -60))
            }
    }
}

private struct MarketStrip: View {
    let line: MarketLine
    let board: Board
    let zh: Bool
    let favorite: Bool
    private var localStamp: String {
        let marketDay = MarketClock.localDateKey(board.date, zone: line.market.zone)
        let displayDay = MarketClock.localDateKey(board.date, zone: board.zone)
        let datePart = marketDay == displayDay ? "" : String(marketDay.suffix(5)).replacingOccurrences(of: "-", with: "/") + " "
        return line.id + "  " + datePart + ClockText.hm(board.date, line.market.zone)
    }

    var stateColor: Color {
        switch line.status.state {
        case .open: return KTColor.accent
        case .breakTime, .holiday: return KTColor.gold
        default: return .secondary
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if favorite { Image(systemName: "star.fill").font(.caption2).foregroundStyle(KTColor.gold) }
                Text(line.title(zh)).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                if line.status.isShortDay {
                    Text(zh ? "短市" : "Short").font(.caption2).foregroundStyle(KTColor.gold)
                }
                Spacer(minLength: 0)
                Text((line.status.isVerified ? "" : "≈ ") + line.state(zh))
                    .font(.caption.weight(.semibold)).foregroundStyle(stateColor)
                Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
            }
            SessionBar(line: line, board: board)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(localStamp)
                    .font(.system(.caption, design: .monospaced))
                Spacer(minLength: 0)
                Text(line.next(board.zone, board.day, zh)).font(.caption.weight(.medium)).monospacedDigit()
            }.foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
        }.padding(.vertical, 11).contentShape(Rectangle())
            .accessibilityElement(children: .combine)
    }
}

private struct SessionBar: View {
    let line: MarketLine
    let board: Board
    var body: some View {
        Canvas { context, size in
            let width = size.width
            let day = board.day
            func x(_ date: Date, _ width: CGFloat) -> CGFloat {
                width * min(1, max(0, date.timeIntervalSince(day.start) / day.duration))
            }
            func bar(_ start: Date, _ end: Date, _ shade: Color) {
                let left = x(start, width)
                let right = x(end, width)
                guard right > left else { return }
                let rect = CGRect(x: left, y: 2, width: right - left, height: 8)
                context.fill(Path(roundedRect: rect, cornerRadius: min(3, rect.width / 2)), with: .color(shade))
            }
            bar(board.day.start, board.day.end, KTColor.line)
            if line.market.isContinuous {
                bar(board.day.start, board.day.end, KTColor.accent)
            }
            for span in line.spans where line.market.isContinuous == false {
                let hour = ClockText.parts(span.start, line.market.zone).hour ?? 0
                let overnight = line.market.group == .futures && hour >= 17
                let shade = overnight ? KTColor.night : KTColor.accent
                if line.id == "NYSE", span.end.timeIntervalSince(span.start) == 6.5 * 3600 {
                    bar(span.start.addingTimeInterval(-19800), span.start, KTColor.accent.opacity(0.23))
                    bar(span.end, span.end.addingTimeInterval(14400), KTColor.accent.opacity(0.23))
                }
                bar(span.start, span.end, shade.opacity(span.isVerified ? 0.92 : 0.58))
            }
            let cursor = min(max(1, width * board.selectedFraction), width - 1)
            let rect = CGRect(x: cursor - 1, y: 0, width: 2, height: size.height)
            context.fill(Path(rect), with: .color(KTColor.gold))
        }.frame(height: 12).accessibilityHidden(true)
    }
}

struct Agenda: View {
    let board: Board
    let zh: Bool
    let live: Bool
    let show: (Market) -> Void
    var upcoming: [MarketLine] {
        board.lines.filter { $0.status.nextChange != nil }.sorted {
            let a = $0.status.nextChange ?? .distantFuture
            let b = $1.status.nextChange ?? .distantFuture
            return a == b ? $0.id < $1.id : a < b
        }
    }
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                Text(zh ? "下一次开收盘" : "Next session changes").font(.title2.bold())
                    .padding(.bottom, 4).accessibilityIdentifier("agenda.root")
                Text(zh ? "每个市场的下一次变化 · ≈ 为估算" : "One event per venue · ≈ estimated")
                    .font(.footnote).foregroundStyle(.secondary).padding(.bottom, 18)
                ForEach(upcoming) { line in
                    if let change = line.status.nextChange {
                        Button { show(line.market) } label: {
                            HStack(alignment: .center) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(ClockText.hm(change, board.zone)).font(.headline.monospacedDigit())
                                    Text(ClockText.day(change, board.zone, zh)).font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(line.title(zh)).font(.subheadline.weight(.medium))
                                    Text((line.status.isVerified ? "" : "≈ ") + line.action(zh))
                                        .font(.caption).foregroundStyle(KTColor.accent)
                                }
                                Spacer(minLength: 2)
                                TimelineView(.periodic(from: .now, by: 1)) { context in
                                    Text(ClockText.remaining(change.timeIntervalSince(live ? context.date : board.date)))
                                        .font(.system(.subheadline, design: .monospaced).weight(.medium))
                                }
                            }.frame(minHeight: 62).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }
    }
}
