import SwiftUI

struct NightCalendar: View {
    let zh: Bool
    let display: TimeZone
    @Environment(\.dismiss) private var dismiss
    @State private var selected = ClockZone.beijing

    private var zone: TimeZone { selected == .local ? display : selected.zone }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    choice(.beijing, zh ? "北京" : "Beijing")
                    choice(.newYork, zh ? "纽约" : "New York")
                    if display != ClockZone.beijing.zone && display != ClockZone.newYork.zone {
                        choice(.local, zh ? "显示时区" : "Display zone")
                    }
                }
                .padding(3).background(KTColor.surface, in: RoundedRectangle(cornerRadius: 15))
                .padding(.horizontal, 18).padding(.vertical, 8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(zh ? "2027 · 中国期货" : "2027 · China futures")
                            .font(.title2.bold())
                        Text(zh ? "上期所黄金 AU · 上海能源原油 SC\n大商所铁矿石 I · 郑商所白糖 SR" :
                                "SHFE Gold AU · INE Crude SC\nDCE Iron Ore I · CZCE Sugar SR")
                            .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                        Text((zh ? "节前收盘当晚停夜盘。下列时间均为 " :
                                "No night session on the closing date in China. Times shown in ") +
                             zone.identifier.replacingOccurrences(of: "_", with: " "))
                            .font(.footnote).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if NightBreak.common.count != NightBreak.notices.count {
                            Text(zh ? "部分时段待确认，请核对交易所公告。" : "Some hours are pending. Check exchange notices.")
                                .foregroundStyle(KTColor.gold)
                        }
                        ForEach(NightBreak.common) { row in
                            card(row)
                        }
                        Text(zh ? "按 2026 年 12 月 18 日公告及常规连续交易时段计算，不含集合竞价。临时调整以交易所公告为准。" :
                                "Based on 18 Dec 2026 notices and regular continuous trading hours. Excludes auctions and unscheduled changes.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(18)
                }
            }
            .background(KTColor.background)
            .navigationTitle(zh ? "节假日夜盘" : "Night sessions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(zh ? "完成" : "Done") { dismiss() }
                        .accessibilityIdentifier("nights.done")
                }
            }
        }
        .tint(KTColor.accent)
    }

    private func choice(_ value: ClockZone, _ name: String) -> some View {
        Button { selected = value } label: {
            Text(name).font(.subheadline.bold())
                .foregroundStyle(selected == value ? KTColor.accent : Color.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected == value ? KTColor.accent.opacity(0.13) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected == value ? .isSelected : [])
        .accessibilityIdentifier("nights." + value.rawValue)
    }

    private func card(_ row: NightBreak) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(zh ? row.notice.zh : row.notice.en, systemImage: "moon.zzz")
                    .font(.headline).foregroundStyle(KTColor.gold)
                Spacer()
                let startOffset = ClockText.offset(row.close, zone)
                let endOffset = ClockText.offset(row.night, zone)
                Text(startOffset == endOffset ? startOffset : startOffset + " → " + endOffset)
                    .font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            bell(zh ? "节前收盘" : "Last close", row.close, "close." + row.id)
            bell(zh ? "节后复市" : "Reopens", row.reopen, "reopen." + row.id)
            bell(zh ? "夜盘恢复" : "Night resumes", row.night, "night." + row.id)
                .foregroundStyle(KTColor.accent)
        }
        .padding(16)
        .background(KTColor.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private func bell(_ title: String, _ time: Date, _ id: String) -> some View {
        let value = MarketClock.localDateKey(time, zone: zone) + "  " + ClockText.hm(time, zone)
        return ViewThatFits(in: .horizontal) {
            HStack {
                Text(title).fixedSize()
                Spacer(minLength: 6)
                Text(verbatim: value).fixedSize()
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(verbatim: value)
            }
        }
        .font(.subheadline.weight(.medium)).monospacedDigit()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title + " " + value)
        .accessibilityIdentifier("nights." + id)
    }
}
