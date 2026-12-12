import Charts
import Foundation
import SwiftUI

struct FXView: View {
    let date: Date
    let zone: TimeZone
    let zh: Bool
    @Environment(\.colorScheme) private var scheme

    private var ink: Color {
        scheme == .dark
            ? Color(red: 0.33, green: 0.86, blue: 0.76)
            : Color(red: 0.01, green: 0.40, blue: 0.36)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if let clock = FXClock(at: date) {
                schedule(clock)
            } else {
                Text(zh ? "无法读取外汇时区" : "FX time zones unavailable")
            }
            Divider()
            archive
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("fx.page")
    }

    private func schedule(_ clock: FXClock) -> some View {
        let trading = clock.isTradingWeek
        let boundary = trading ? clock.week.end : clock.week.start
        let status = trading ? (zh ? "交易周内" : "Trading week") : (zh ? "周末休市" : "Weekend")
        let next = trading ? (zh ? "本周结束" : "Week ends") : (zh ? "下周开始" : "Week starts")
        let tag = zone.identifier.replacingOccurrences(of: "_", with: " ")
        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(zh ? "场外外汇  /  预计活跃时段" : "OTC FX  /  Estimated activity")
                    .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                Text(status).font(.title.bold()).foregroundStyle(trading ? ink : Color.primary)
                Text(next + "  " + stamp(boundary))
                    .font(.headline).monospacedDigit()
                Text(tag).font(.caption).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 14) {
                ForEach(FXCity.allCases) { city in
                    if let span = clock.window(city) {
                        row(city.name(zh), span: span)
                        if city == .newYork { EmptyView() } else { Divider() }
                    }
                }
            }
            .padding(16)
            .background(ink.opacity(scheme == .dark ? 0.08 : 0.06), in: RoundedRectangle(cornerRadius: 20))
            Text(zh ? "时段重叠" : "Session overlaps").font(.title3.bold())
            pair(.sydney, .tokyo, clock)
            pair(.tokyo, .london, clock)
            pair(.london, .newYork, clock)
            Text(zh
                ? "显示当前或下一时段。按各地工作日估算，悉尼 07–16 时、东京 09–18 时、伦敦和纽约 08–17 时。交易周按纽约周日 17 时至周五 17 时计算，自动调整夏令时。节假日和各平台的交易安排可能有差异。"
                : "Current or next window, estimated from local weekdays. Sydney 07–16, Tokyo 09–18, London and New York 08–17. The week runs from Sunday 17:00 to Friday 17:00 New York time. Daylight saving is included. Holidays and dealer hours may vary.")
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func pair(_ a: FXCity, _ b: FXCity, _ clock: FXClock) -> some View {
        if let span = clock.overlap(a, b) {
            let hours = Int(span.duration / 3600)
            let title = a.name(zh) + " × " + b.name(zh)
            row(title, span: span, detail: String(hours) + (zh ? " 小时" : " h"))
        }
    }

    private func row(_ title: String, span: DateInterval, detail: String? = nil) -> some View {
        let active = span.start <= date && date < span.end
        let status = active ? (zh ? "活跃" : "Active") : (zh ? "下一场" : "Next")
        let label = [detail, status].compactMap { $0 }.joined(separator: " · ")
        let time = stamp(span.start) + " – " + stamp(span.end, withDate: crossesDay(span))
        return VStack(alignment: .leading, spacing: 5) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(title).fixedSize()
                    Spacer(minLength: 8)
                    Text(label).font(.caption.weight(.semibold)).fixedSize()
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                    Text(label).font(.caption.weight(.semibold))
                }
            }
            .font(.headline)
            .foregroundStyle(active ? ink : Color.primary)
            Text(time).font(.subheadline).monospacedDigit().foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func crossesDay(_ interval: DateInterval) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.isDate(interval.start, inSameDayAs: interval.end) == false
    }

    private func stamp(_ value: Date, withDate: Bool = true) -> String {
        let style = DateFormatter()
        style.locale = Locale(identifier: zh ? "zh_CN" : "en_US_POSIX")
        style.calendar = Calendar(identifier: .gregorian)
        style.timeZone = zone
        style.dateFormat = withDate ? (zh ? "M月d日 HH:mm" : "MMM d HH:mm") : "HH:mm"
        return style.string(from: value)
    }

    private var archive: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(zh ? "日均成交额估算" : "Estimated daily turnover").font(.title3.bold())
            Text(zh ? "K Timeline 历史估算 · 2024–25 · 十亿美元" : "K Timeline archive · 2024–25 · USD billions")
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(zh ? "非官方历史数据，各市场统计口径不同，不能直接比较。"
                    : "Unofficial historical estimates. Definitions vary across markets, so amounts are not directly comparable.")
                .font(.footnote).foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 14) {
                ForEach(FXEstimate.archive) { item in
                    let name = zh ? item.zh : item.en
                    GridRow {
                        Text(name)
                        Chart {
                            BarMark(x: .value("USD", item.amount), y: .value("Market", name), height: .fixed(8))
                                .foregroundStyle(ink)
                                .cornerRadius(3)
                        }
                        .chartXScale(domain: 0...7500)
                        .chartXAxis(.hidden)
                        .chartYAxis(.hidden)
                        .frame(height: 16)
                        .accessibilityHidden(true)
                        Text(item.amount.formatted(.number.locale(Locale(identifier: "en_US"))))
                            .monospacedDigit().gridColumnAlignment(.trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .font(.subheadline)
            .padding(.vertical, 6)
            Divider()
            Text(zh ? "国际清算银行（BIS）统计，2025 年 4 月，全球场外外汇即期及衍生品日均成交额为 9.5 万亿美元。"
                    : "The BIS reported USD 9.5 trillion per day in global OTC FX spot and derivatives turnover in April 2025.")
                .font(.footnote).foregroundStyle(.secondary)
            if let url = URL(string: "https://www.bis.org/publications/qr-202512/global-fx-markets-when-hedging-takes-centre-stage") {
                Link(destination: url) {
                    Label(zh ? "查看 BIS 研究" : "Read the BIS study", systemImage: "arrow.up.right")
                        .font(.footnote.weight(.semibold)).foregroundStyle(ink)
                }
            }
        }
    }
}

private struct FXEstimate: Identifiable, Sendable {
    var id: String { en }
    let en: String
    let zh: String
    let amount: Int

    static let archive: [FXEstimate] = [
        .init(en: "FX", zh: "外汇", amount: 7500),
        .init(en: "Rates", zh: "利率", amount: 6500),
        .init(en: "Govt debt", zh: "政府债券", amount: 2700),
        .init(en: "Equities", zh: "股票", amount: 350),
        .init(en: "Gold", zh: "黄金", amount: 160),
        .init(en: "Oil", zh: "石油", amount: 120),
        .init(en: "Crypto", zh: "加密资产", amount: 80),
        .init(en: "Silver", zh: "白银", amount: 30)
    ]
}
