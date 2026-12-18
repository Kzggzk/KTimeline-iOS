import Foundation
import SwiftUI

struct MarketDetail: View {
    let market: Market
    let date: Date
    let zone: TimeZone
    let zh: Bool
    @Binding var favorites: String
    let live: Bool

    @State private var showingOpen: Set<String> = []
    @State private var showingChanges = false
    @Environment(\.dismiss) private var dismiss

    private var saved: [String] { favorites.split(separator: ",").map(String.init) }
    private var isFavorite: Bool { saved.contains(market.id) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if live {
                        TimelineView(.everyMinute) { tick in
                            VStack(alignment: .leading, spacing: 24) {
                                overview(at: tick.date)
                                week(from: tick.date)
                            }
                        }
                    } else {
                        overview(at: date)
                        week(from: date)
                    }
                    scope
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(KTColor.background)
            .navigationTitle(market.id)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(zh ? "关闭" : "Close")
                    .accessibilityIdentifier("detail.close")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        var ids = saved
                        if isFavorite {
                            ids.removeAll { $0 == market.id }
                        } else {
                            ids.append(market.id)
                        }
                        favorites = ids.joined(separator: ",")
                    } label: {
                        Image(systemName: isFavorite ? "star.fill" : "star")
                            .foregroundStyle(isFavorite ? KTColor.gold : Color.primary)
                    }
                    .accessibilityLabel(isFavorite
                        ? (zh ? "取消收藏" : "Remove from favorites")
                        : (zh ? "收藏" : "Add to favorites"))
                    .accessibilityIdentifier("detail.favorite")
                }
            }
        }
        .sheet(isPresented: $showingChanges) {
            NavigationStack {
                Group {
                    if live {
                        TimelineView(.everyMinute) { tick in changesView(at: tick.date) }
                    } else {
                        changesView(at: date)
                    }
                }
                .navigationTitle(zh ? "假期与特别时段" : "Holiday calendar")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(zh ? "完成" : "Done") { showingChanges = false }
                            .accessibilityIdentifier("changes.done")
                    }
                }
            }
        }
        .tint(KTColor.accent)
    }

    private func overview(at moment: Date) -> some View {
        let now = MarketClock.snapshot(market, at: moment)
        return VStack(alignment: .leading, spacing: 16) {
            Text(zh ? market.zh : market.en)
                .font(.title.bold())
                .fixedSize(horizontal: false, vertical: true)
            if live == false {
                let selected = MarketClock.localDateKey(moment, zone: zone) + "  " + clock(moment, in: zone)
                Text((zh ? "预览时间  " : "Preview  ") + selected + "  ·  " + zone.identifier)
                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 7) {
                    Circle().fill(now.state == .open ? KTColor.accent : KTColor.gold)
                        .frame(width: 7, height: 7)
                    Text(status(now.state)).font(.subheadline.weight(.semibold))
                    Spacer(minLength: 4)
                    if now.state == .unknown && now.isShortDay {
                        Text(zh ? "半日市" : "Half day")
                            .font(.caption.bold()).foregroundStyle(KTColor.gold)
                    } else if now.isVerified == false {
                        Text(zh ? "估算" : "Estimated")
                            .font(.caption.bold()).foregroundStyle(KTColor.gold)
                    }
                }
                if let next = now.nextChange {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event(now, next: next)).font(.subheadline).foregroundStyle(.secondary)
                        if live {
                            // Refresh only the digits each second. The schedule uses minute boundaries.
                            TimelineView(.periodic(from: moment, by: 1)) { tick in
                                digits(until: next, from: tick.date)
                            }
                        } else {
                            digits(until: next, from: moment)
                        }
                    }
                    Divider()
                    instant(next, in: market.zone, label: zh ? "市场时间" : "Market time")
                    instant(next, in: zone, label: zh ? "显示时区" : "Display time")
                } else {
                    if now.state == .unknown && now.isShortDay {
                        Text(zh ? "已确认缩短交易，具体时间待核实。" :
                                 "Short session confirmed. Exact hours pending.")
                            .font(.headline)
                    } else {
                        Text(market.isContinuous
                         ? (zh ? "全天交易，无固定收盘时间。" : "Trades around the clock with no scheduled close.")
                         : (zh ? "暂无下一时段，请查看市场公告。" : "No upcoming session found. Check the market notice."))
                            .font(.headline)
                    }
                    Divider()
                    instant(moment, in: market.zone, label: zh ? "市场时间" : "Market time")
                    instant(moment, in: zone, label: zh ? "显示时区" : "Display time")
                }
            }
            .padding(18)
            .background(KTColor.surface, in: RoundedRectangle(cornerRadius: 22))
        }
    }

    private func status(_ state: MarketState) -> String {
        switch state {
        case .open: return zh ? "交易中" : "Open"
        case .breakTime: return zh ? "盘中休息" : "Session break"
        case .weekend: return zh ? "周末休市" : "Weekend"
        case .holiday: return zh ? "假日休市" : "Holiday"
        case .closed: return zh ? "休市" : "Closed"
        case .unknown: return zh ? "时段待确认" : "Schedule unavailable"
        }
    }

    private func event(_ snapshot: MarketSnapshot, next: Date) -> String {
        switch snapshot.state {
        case .open:
            if let opening = snapshot.nextOpen, opening > next,
               opening.timeIntervalSince(next) <= 3 * 3600,
               opening < MarketClock.dayWindow(containing: next, zone: market.zone).end {
                return zh ? "距离休息" : "Break starts in"
            }
            return zh ? "距离收盘" : "Closes in"
        case .breakTime: return zh ? "距离复市" : "Resumes in"
        default: return zh ? "距离开盘" : "Opens in"
        }
    }

    private func digits(until next: Date, from start: Date) -> some View {
        let seconds = max(0, Int(next.timeIntervalSince(start).rounded(.up)))
        let stamp = String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
        return Text(verbatim: stamp)
            .font(.system(size: 44, weight: .semibold, design: .rounded))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
            .foregroundStyle(KTColor.accent)
            .contentTransition(.numericText(countsDown: true))
            .accessibilityIdentifier("detail.countdown")
    }

    private func instant(_ value: Date, in timeZone: TimeZone, label: String) -> some View {
        let key = MarketClock.localDateKey(value, zone: timeZone)
        let location = timeZone.identifier.replacingOccurrences(of: "_", with: " ")
        let minutes = timeZone.secondsFromGMT(for: value) / 60
        let offset = (minutes < 0 ? "UTC−" : "UTC+") + String(format: "%02d:%02d", abs(minutes) / 60, abs(minutes) % 60)
        let stamp = key + "  " + clock(value, in: timeZone)
        return VStack(alignment: .leading, spacing: 4) {
            Text(label + "  ·  " + location).font(.caption).foregroundStyle(.secondary)
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(verbatim: stamp).fixedSize()
                    Spacer(minLength: 8)
                    Text(verbatim: offset).font(.caption).fixedSize()
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: stamp)
                    Text(verbatim: offset).font(.caption)
                }
            }
            .font(.subheadline.weight(.medium)).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private func clock(_ value: Date, in timeZone: TimeZone) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let parts = cal.dateComponents([.hour, .minute], from: value)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    private func week(from start: Date) -> some View {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = market.zone
        let today = cal.startOfDay(for: start)
        let days = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
        return VStack(alignment: .leading, spacing: 14) {
            if market.group == .stocks {
                Button { showingChanges = true } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "calendar")
                        Text(zh ? "90 天假期与特别时段" : "90-day holiday calendar")
                            .font(.subheadline.bold()).multilineTextAlignment(.leading)
                        Spacer(minLength: 2)
                        Image(systemName: "chevron.right").font(.caption.bold())
                    }
                    .padding(.horizontal, 16).frame(minHeight: 52)
                    .background(KTColor.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
                }
                .accessibilityIdentifier("detail.changes")
            }
            Text(zh ? "未来七天" : "Next seven days").font(.title3.bold())
            Text(zh ? "按市场当地日期展示，跨夜时段在午夜分段。"
                    : "Market-local dates. Overnight sessions split at midnight.")
                .font(.footnote).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(days, id: \.self) { day in
                    if day > today { Divider() }
                    dayRow(day, calendar: cal, today: day == today)
                }
            }
            .padding(16)
            .background(KTColor.surface, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func dayRow(_ day: Date, calendar: Calendar, today: Bool) -> some View {
        let interval = MarketClock.dayWindow(containing: day, zone: market.zone)
        let spans = MarketClock.spans(market, from: interval.start, to: interval.end)
        let key = MarketClock.localDateKey(day, zone: market.zone)
        let rule = MarketCalendar.rule(for: market, day: key)
        let weekday = calendar.component(.weekday, from: day)
        let days = zh ? ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
                      : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let heading = String(key.suffix(5)) + "  " + days[weekday - 1]
        var notes: [String] = []
        var estimated = spans.contains { $0.isVerified == false }
        switch rule {
        case .shortDayPending: notes.append(zh ? "半日市 · 时间待核" : "Half day · Hours pending")
        case .unverified: estimated = true
        case .special(let hours):
            let regular = market.sessions(on: day, day: weekday)
            let actualMinutes = hours.reduce(0) { $0 + $1.end - $1.start }
            let normalMinutes = regular.reduce(0) { $0 + $1.end - $1.start }
            if NightBreak.contracts.contains(market.id) {
                notes.append(zh ? "当晚无夜盘" : "No evening session")
            } else if actualMinutes < normalMinutes {
                notes.append(zh ? "缩短交易" : "Short day")
            } else {
                notes.append(zh ? "特别时段" : "Special hours")
            }
        case .closed: notes.append(zh ? "假日休市" : "Holiday")
        case .regular: break
        }
        if spans.isEmpty && notes.isEmpty { notes.append(zh ? "休市" : "Closed") }
        if estimated { notes.append(zh ? "估算" : "Estimated") }
        let hours = spans.map { span in
            let first = clock(max(span.start, interval.start), in: market.zone)
            let last = span.end >= interval.end ? "24:00" : clock(span.end, in: market.zone)
            return first + "–" + last
        }
        let breaks = zip(spans, spans.dropFirst()).compactMap { left, right -> String? in
            guard left.end < right.start, right.start.timeIntervalSince(left.end) <= 3 * 3600 else { return nil }
            let a = clock(left.end, in: market.zone)
            let b = clock(right.start, in: market.zone)
            let noon = a >= "11:00" && a <= "12:30" && b <= "14:30"
            let title = noon ? (zh ? "午休" : "Lunch") : (zh ? "休息" : "Break")
            return title + " " + a + "–" + b
        }
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(heading).font(.subheadline.bold()).foregroundStyle(today ? KTColor.accent : Color.primary)
                Spacer(minLength: 0)
                Text(notes.joined(separator: " · ")).font(.caption.weight(.medium))
                    .foregroundStyle(estimated ? KTColor.gold : Color.secondary)
            }
            if hours.isEmpty == false {
                Text(hours.joined(separator: "   ")).font(.subheadline).monospacedDigit()
            }
            if breaks.isEmpty == false {
                Text(breaks.joined(separator: "   ")).font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private func changesView(at moment: Date) -> some View {
        let plan = SessionChanges(market: market, from: moment)
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(market.id + (zh ? "  ·  90 天" : "  ·  90 days"))
                        .font(.title2.bold())
                    Text(plan.firstDay + "  –  " + plan.lastDay)
                        .font(.subheadline).monospacedDigit()
                    Text(zh ? "按市场当地日期排列" : "Dates follow the exchange calendar")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if plan.hasGaps {
                    Label(zh ? "部分日期尚未核实，仅列出已确认的变动。" :
                            "Some dates are unverified. Only confirmed changes are listed.",
                          systemImage: "exclamationmark.circle")
                        .font(.footnote).foregroundStyle(KTColor.gold)
                }
                if plan.entries.isEmpty {
                    Text(zh ? "这段时间内暂无已确认的变动。" : "No confirmed changes in this period.")
                        .font(.headline).padding(.vertical)
                }
                ForEach(plan.entries) { entry in
                    calendarCard(entry)
                }
                scope
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(KTColor.background)
    }

    private func calendarCard(_ entry: SessionChanges.Entry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            switch entry.kind {
            case .shortDayPending:
                Label(entry.id + (zh ? "  ·  半日市" : "  ·  Half day"), systemImage: "clock")
                    .foregroundStyle(KTColor.gold)
                Text(zh ? "具体交易时间待核实，请查看交易所公告。" :
                        "Exact hours pending. Check the exchange notice.")
                    .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("changes.pending." + entry.id)
            case .special(let opens, let closes):
                Label(entry.id + (zh ? "  ·  特别时段" : "  ·  Special hours"),
                      systemImage: "clock.badge.exclamationmark")
                    .foregroundStyle(KTColor.gold)
                let opening = showingOpen.contains(entry.id)
                HStack(spacing: 8) {
                    timeButton(entry.id, time: opens, open: true, selected: opening)
                    timeButton(entry.id, time: closes, open: false, selected: opening == false)
                }
                let action = opening ? (zh ? "开盘" : "Open") : (zh ? "收盘" : "Close")
                pairedTime(opening ? opens : closes, action: action, id: entry.id)
            case .holiday(let reopens):
                Label(entry.id + (zh ? "  ·  假日休市" : "  ·  Holiday"),
                      systemImage: "calendar.badge.minus")
                Divider()
                if let reopens {
                    pairedTime(reopens, action: zh ? "复市" : "Reopens", id: entry.id)
                } else {
                    Text(zh ? "复市时间待确认" : "Reopening unconfirmed").font(.footnote)
                }
            }
        }
        .font(.headline).monospacedDigit()
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(KTColor.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private func timeButton(_ day: String, time: Date, open: Bool, selected: Bool) -> some View {
        let title = open ? (zh ? "开盘" : "Open") : (zh ? "收盘" : "Close")
        return Button {
            if open { showingOpen.insert(day) } else { showingOpen.remove(day) }
        } label: {
            Text(title + "  " + clock(time, in: market.zone))
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selected ? KTColor.accent : Color.primary)
                .background(selected ? KTColor.accent.opacity(0.14) : KTColor.background,
                            in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier((open ? "changes.open." : "changes.close.") + day)
    }

    private func pairedTime(_ time: Date, action: String, id: String) -> some View {
        Group {
            instant(time, in: market.zone, label: action)
            instant(time, in: zone, label: zh ? "显示时区" : "Display time")
                .foregroundStyle(KTColor.accent)
                .accessibilityIdentifier("changes.display." + id)
        }
    }

    private var scope: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(zh ? "时段说明" : "Schedule coverage").font(.headline)
            Text(zh ? market.noteZH : market.noteEN)
            Text(zh ? "估算时段按常规周历推算。离线日历不含突发停市，请以市场最新公告为准。"
                    : "Estimates use regular weekly hours. The offline calendar cannot detect unscheduled closures. Check the latest venue notices.")
                .foregroundStyle(.secondary)
            if let url = URL(string: market.url), url.scheme == "https", let _ = url.host() {
                Link(destination: url) {
                    Label(zh ? "查看官方来源" : "Official source", systemImage: "arrow.up.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
            }
        }
        .font(.footnote)
        .fixedSize(horizontal: false, vertical: true)
    }
}
