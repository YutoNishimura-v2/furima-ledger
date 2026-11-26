import SwiftUI
import WidgetKit

private struct ProfitEntry: TimelineEntry {
    let date: Date
    let profit: Int?
}

private struct ProfitProvider: TimelineProvider {
    func placeholder(in context: Context) -> ProfitEntry {
        ProfitEntry(date: .now, profit: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (ProfitEntry) -> Void) {
        let date = Date.now
        completion(ProfitEntry(date: date, profit: loadSnapshot()?.profit(at: date)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ProfitEntry>) -> Void) {
        let now = Date.now
        let snapshot = loadSnapshot()
        var entries = [ProfitEntry(date: now, profit: snapshot?.profit(at: now))]
        if let snapshot, snapshot.entitledUntil > now {
            if snapshot.monthEnd > now, snapshot.monthEnd < snapshot.entitledUntil {
                entries.append(ProfitEntry(date: snapshot.monthEnd, profit: 0))
            }
            entries.append(ProfitEntry(date: snapshot.entitledUntil, profit: nil))
        }
        completion(Timeline(entries: entries, policy: .never))
    }

    private func loadSnapshot() -> ProfitWidgetSnapshot? {
        guard let url = ProfitWidgetSnapshot.fileURL, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(ProfitWidgetSnapshot?.self, from: data)
    }
}

@main
struct MonthlyProfitWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ProfitWidgetSnapshot.kind, provider: ProfitProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                Text("今月の利益")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let profit = entry.profit {
                    Text(profit.formatted(.currency(code: "JPY").locale(Locale(identifier: "ja_JP"))))
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .privacySensitive()
                } else {
                    Text("アプリでプロプランを確認")
                        .font(.footnote)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("今月の利益")
        .description("プロプランで今月の利益を表示します。")
        .supportedFamilies([.systemSmall])
    }
}
