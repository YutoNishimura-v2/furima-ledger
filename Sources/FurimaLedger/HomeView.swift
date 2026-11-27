import LedgerDomain
import OSLog
import SwiftData
import SwiftUI
import UserNotifications
import WidgetKit

@MainActor
struct HomeView: View {
    @Environment(SubscriptionStore.self) private var subscriptions
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @Query(sort: \Item.createdAt, order: .reverse) private var items: [Item]
    @State private var screen: EditorScreen?
    @State private var notice: String?
    @State private var statusFilter: ItemStatus?
    @State private var summaryPeriod: SummaryPeriod = .month
    @Environment(\.modelContext) private var context

    var body: some View {
        let realItems = items.filter { $0.isSample != true }
        let sample = items.first { $0.isSample == true }
        let sales = realItems.compactMap(\.sale)
        let activeItems = realItems.filter { $0.status.isActive }
        let visibleItems = activeItems.filter { statusFilter == nil || $0.status == statusFilter }
        let history = realItems.filter { !$0.status.isActive }.sorted {
            ($0.soldAt ?? $0.createdAt) > ($1.soldAt ?? $1.createdAt)
        }
        let defaults = Defaults(data: defaultsData)
        let snapshot = widgetSnapshot(date: .now, sales: sales)
        let itemLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout())
        return NavigationStack {
            TimelineView(.everyMinute) { timeline in
                List {
                    Section {
                        let summary = Ledger.periodSummary(sales, period: summaryPeriod, asOf: timeline.date)
                        NavigationLink {
                            if summaryPeriod == .month {
                                MonthView(sales: sales) { screen = .quickSale }
                            } else {
                                YearView(items: realItems, add: { screen = .add }, sell: { screen = .quickSale })
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ProfitAmount(
                                    title: Ledger.periodTitle(period: summaryPeriod, asOf: timeline.date),
                                    amount: summary.current.profit
                                )
                                if summary.current.count > 0 || summary.previous.count > 0 {
                                    Text(Ledger.changeText(summary.change.profit, period: summaryPeriod))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                itemLayout {
                                    Text("売上 \(yenText(summary.current.sales))")
                                        .font(.headline)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                    if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                                    Text(summary.marginChipText)
                                        .font(.caption.weight(.semibold))
                                        .monospacedDigit()
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.secondary.opacity(0.14), in: Capsule())
                                }
                            }
                            .padding(.vertical, 6)
                        }
                        .accessibilityIdentifier("home-profit-link")

                        Picker("集計期間", selection: $summaryPeriod) {
                            ForEach(SummaryPeriod.allCases) { option in
                                Text(option.title).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("home-period-toggle")

                        if summary.current.count == 0 {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(summaryPeriod == .month ? "今月の売上はまだありません。" : "今年の売上はまだありません。")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Button("売上を記録する") { screen = .quickSale }
                                    .buttonStyle(.borderedProminent)
                                    .frame(minHeight: 44)
                                    .accessibilityIdentifier("売れた")
                            }
                            .padding(.vertical, 4)
                        } else {
                            DisclosureGroup("集計の内訳") {
                                VStack(spacing: 6) {
                                    BreakdownRow(title: "仕入れ", amount: summary.current.cost, share: summary.costShareText)
                                    BreakdownRow(title: "送料", amount: summary.current.shipping, share: summary.shippingShareText)
                                    BreakdownRow(title: "手数料", amount: summary.current.fees, share: summary.feesShareText)
                                    BreakdownRow(title: "梱包", amount: summary.current.packing, share: summary.packingShareText)
                                }
                                .padding(.vertical, 4)

                                let columns = Array(
                                    repeating: GridItem(.flexible(), spacing: 8),
                                    count: dynamicTypeSize >= .xxLarge ? 1 : 3
                                )
                                LazyVGrid(columns: columns, spacing: 8) {
                                    SummaryMetricCard(
                                        title: "件数",
                                        value: "\(summary.current.count)件",
                                        change: Ledger.changeText(summary.change.count, period: summaryPeriod, unit: "件")
                                    )
                                    SummaryMetricCard(
                                        title: "平均利益",
                                        value: yenText(summary.current.averageProfit),
                                        change: Ledger.changeText(summary.change.averageProfit, period: summaryPeriod)
                                    )
                                    SummaryMetricCard(
                                        title: "総費用",
                                        value: yenText(summary.current.cost + summary.current.expenses),
                                        change: Ledger.changeText(
                                            summary.current.cost - summary.previous.cost + summary.change.expenses,
                                            period: summaryPeriod
                                        )
                                    )
                                }
                                .padding(.vertical, 4)
                            }

                            Button {
                                screen = .quickSale
                            } label: {
                                Label("売れた", systemImage: "plus")
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("売れた")
                        }
                    }
                    if let notice { Text(notice).foregroundStyle(.red) }
                    if let sample {
                        Section("サンプル（集計対象外）") {
                            itemLabel(sample, defaults: defaults)
                            Button("サンプルを削除", role: .destructive) {
                                context.delete(sample)
                                notice = saveLedger(context) ? nil : saveError
                            }
                        }
                    } else if realItems.isEmpty {
                        Button("サンプルを表示（集計対象外）") { addSample() }
                    }
                    Section("商品") {
                        if activeItems.isEmpty {
                            Button("在庫の商品を追加") { screen = .add }
                        }
                        if !activeItems.isEmpty {
                            statusFilters(activeItems)
                            if visibleItems.isEmpty {
                                Text("この状態の商品はありません").foregroundStyle(.secondary)
                            }
                        }
                        ForEach(visibleItems) { item in
                            itemLayout {
                                Button {
                                    screen = .item(item)
                                } label: {
                                    itemLabel(item, defaults: defaults)
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)
                                .foregroundStyle(.primary)
                                .accessibilityLabel(Text(item.ledgerRowLabel))

                                Button {
                                    screen = .sale(item)
                                } label: {
                                    Text("売却").fontWeight(.semibold)
                                        .frame(minWidth: 44, minHeight: 44)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("\(item.name)の売却を記録")
                            }
                        }
                    }
                    if !history.isEmpty {
                        Section("取引履歴") {
                            ForEach(history.prefix(10)) { item in
                                historyRow(item, defaults: defaults)
                            }
                            if history.count > 10 {
                                NavigationLink("すべての取引履歴を見る") {
                                    List(history) { item in
                                        historyRow(item, defaults: defaults)
                                    }
                                    .navigationTitle("取引履歴")
                                }
                            }
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                itemLayout {
                    NavigationLink("在庫の確認") {
                        InventoryView(edit: { screen = .item($0) }, sell: { screen = .sale($0) }, add: { screen = .add })
                    }
                    .accessibilityIdentifier("inventory-link")

                    NavigationLink("年間集計・CSV") { YearView(items: realItems, add: { screen = .add }, sell: { screen = .quickSale }) }
                        .accessibilityIdentifier("year-link")
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
            }
            .navigationTitle("フリマ台帳")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { screen = .defaults } label: {
                        Label("初期値の設定", systemImage: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { screen = .add } label: {
                        Label("商品を追加", systemImage: "plus")
                    }
                    .accessibilityIdentifier("add-item")
                }
            }
            .sheet(item: $screen) { editor in
                NavigationStack {
                    switch editor {
                    case .quickSale:
                        SaleEditor { screen = nil }
                    case .add:
                        ItemEditor { screen = nil }
                    case .item(let item):
                        ItemEditor(item: item) { screen = nil }
                    case .sale(let item):
                        SaleEditor(item: item) { screen = nil }
                    case .defaults:
                        DefaultsEditor { screen = nil }
                    }
                }
            }
        }
        .onChange(of: snapshot, initial: true) { _, value in
            if !ScreenshotDemo.enabled, subscriptions.hasCheckedEntitlement { publishWidget(value) }
        }
        .onChange(of: subscriptions.hasCheckedEntitlement) { _, checked in
            if !ScreenshotDemo.enabled, checked, snapshot == nil { publishWidget(nil) }
        }
    }

    private func statusFilters(_ items: [Item]) -> some View {
        let counts = Dictionary(grouping: items, by: \.status).mapValues(\.count)
        return ScrollView(.horizontal) {
            HStack(spacing: 8) {
                statusChip("すべて", count: items.count, status: nil)
                ForEach(ItemStatus.allCases.filter(\.isActive)) { status in
                    statusChip(status.title, count: counts[status, default: 0], status: status)
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func statusChip(_ title: String, count: Int, status: ItemStatus?) -> some View {
        let selected = statusFilter == status
        return Button {
            statusFilter = status
        } label: {
            Text("\(title) \(count)件")
                .font(.subheadline)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(selected ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.1), in: Capsule())
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.primary)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func itemLabel(_ item: Item, defaults: Defaults) -> some View {
        HStack {
            ItemThumbnail(data: item.photoData)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(.headline)
                let marketplace = defaults.marketplaceTitle(for: item.marketplaceKey)
                let metadataLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(spacing: 6))
                metadataLayout {
                    Text(item.status.title)
                    Text(marketplace)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.12), in: Capsule())
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if let sale = item.sale {
                    metadataLayout {
                        Text(yenText(sale.price))
                        Text(sale.profit > 0 ? "+\(yenText(sale.profit))" : yenText(sale.profit))
                            .fontWeight(.semibold)
                            .foregroundStyle(sale.profit < 0 ? Color.red : sale.profit > 0 ? Color(uiColor: .systemGreen) : .primary)
                    }
                    .font(.subheadline)
                    .monospacedDigit()
                    Text(sale.date, format: .dateTime.month().day().locale(Locale(identifier: "ja_JP")))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if item.status.isActive {
                    Text("出品 \(yenText(item.listingPrice))")
                        .font(.subheadline)
                        .monospacedDigit()
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(item.ledgerRowLabel))
    }

    @ViewBuilder
    private func historyRow(_ item: Item, defaults: Defaults) -> some View {
        if item.status == .sold {
            Button { screen = .sale(item) } label: {
                itemLabel(item, defaults: defaults)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .foregroundStyle(.primary)
            .accessibilityLabel(Text(item.ledgerRowLabel))
        } else {
            itemLabel(item, defaults: defaults)
        }
    }

    private func addSample() {
        let sample = Item(name: "サンプル・文庫本", purchaseCost: 200, listingPrice: 1_000,
                          marketplaceKey: Marketplace.mercari.rawValue, status: .sold)
        guard let sale = Sale(date: .now, price: 1_000, feeRate: 1_000, method: .none, cost: 200) else { return }
        sample.isSample = true
        sample.record(sale, method: .none)
        context.insert(sample)
        notice = saveLedger(context) ? nil : saveError
    }

    private func widgetSnapshot(date: Date, sales: [Sale]) -> ProfitWidgetSnapshot? {
        guard subscriptions.plan.allowsProFeatures, let expiration = subscriptions.entitlementExpiration,
              let month = Ledger.calendar.dateInterval(of: .month, for: date) else { return nil }
        let profit = Ledger.monthlyTotals(sales, containing: date).profit
        return ProfitWidgetSnapshot(monthStart: month.start, monthEnd: month.end,
                                    profit: profit, entitledUntil: expiration)
    }

    private func publishWidget(_ snapshot: ProfitWidgetSnapshot?) {
        do {
            guard let url = ProfitWidgetSnapshot.fileURL else { throw CocoaError(.fileNoSuchFile) }
            let data = try JSONEncoder().encode(snapshot)
            guard (try? Data(contentsOf: url)) != data else { return }
            try data.write(to: url, options: .atomic)
            WidgetCenter.shared.reloadTimelines(ofKind: ProfitWidgetSnapshot.kind)
        } catch {
            let failureCode = (error as NSError).code
            Logger(subsystem: "app.furimaledger.ios", category: "widget")
                .error("ウィジェットの同期に失敗しました。 \(failureCode, privacy: .private)")
        }
    }
}

@MainActor
private struct InventoryView: View {
    @Environment(SubscriptionStore.self) private var subscriptions
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @Query(sort: \Item.createdAt) private var items: [Item]
    @State private var onlyLongUnsold = false
    @State private var showingPaywall = false
    @State private var searchText = ""
    @State private var reminderScheduled = false
    @State private var updatingReminder = false
    @State private var reminderNotice: String?
    private let reminderID = "inventory-review"
    let edit: (Item) -> Void
    let sell: (Item) -> Void
    let add: () -> Void

    var body: some View {
        let itemLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout())
        TimelineView(.everyMinute) { timeline in
            let date = timeline.date
            let defaults = Defaults(data: defaultsData)
            let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let activeItems = items.filter { $0.isSample != true && $0.status.isActive }
            let agedIDs = Set(activeItems.filter { daysInStock($0, asOf: date) > Ledger.longUnsoldDays }.map(\.persistentModelID))
            let rows = activeItems.filter { item in
                (!onlyLongUnsold || agedIDs.contains(item.persistentModelID)) &&
                    (term.isEmpty || item.name.localizedStandardContains(term))
            }
            let records = items.filter { $0.isSample != true && ($0.status.isActive || $0.status == .sold) }.map {
                InventoryRecord(createdAt: $0.createdAt, soldAt: $0.status == .sold ? $0.soldAt : nil)
            }
            let rate = Ledger.monthlySellThrough(records, asOf: date)
            List {
                DisclosureGroup {
                    Text("今月の売却件数 ÷（今月の売却件数＋現在庫数）")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } label: {
                    LabeledContent("今月の販売率", value: rate?.formatted(.percent.precision(.fractionLength(0...1))) ?? "—")
                }
                Section {
                    Toggle("長く売れていない \(agedIDs.count)件", isOn: $onlyLongUnsold)
                        .accessibilityIdentifier("inventory-aging-filter")
                } footer: {
                    if onlyLongUnsold { Text("登録から\(Ledger.longUnsoldDays)日を超えた商品") }
                }
                Section {
                    if rows.isEmpty {
                        if !term.isEmpty {
                            Button("商品名の検索を解除") { searchText = "" }
                        } else if onlyLongUnsold {
                            Button("絞り込みを解除") { onlyLongUnsold = false }
                        } else {
                            Button("在庫の商品を追加", action: add)
                        }
                    }
                    ForEach(rows) { item in
                        itemLayout {
                            Button { edit(item) } label: {
                                HStack {
                                    ItemThumbnail(data: item.photoData)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.name).font(.headline)
                                        Text("出品 \(yenText(item.listingPrice)) ・ \(defaults.marketplaceTitle(for: item.marketplaceKey))")
                                            .font(.subheadline)
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                        Text("\(item.status.title) ・ 在庫\(daysInStock(item, asOf: date))日")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .foregroundStyle(.primary)
                            .accessibilityLabel(Text("\(item.name)、\(item.status.title)、出品価格\(yenText(item.listingPrice))、\(defaults.marketplaceTitle(for: item.marketplaceKey))、在庫\(daysInStock(item, asOf: date))日"))
                            Button { sell(item) } label: {
                                Text("売却").fontWeight(.semibold)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("\(item.name)の売却を記録")
                        }
                    }
                } header: {
                    Text("取引完了前 \(rows.count)件")
                }
                Section("在庫の見直し通知") {
                    Button(reminderScheduled ? "見直し通知を取り消す" : "24時間後に知らせる") {
                        updatingReminder = true
                        Task { await updateReminder() }
                    }
                    .disabled(updatingReminder || (!reminderScheduled && activeItems.isEmpty))
                    if let reminderNotice { Text(reminderNotice).font(.footnote) }
                }
            }
        }
        .navigationTitle("在庫の確認")
        .searchable(text: $searchText, prompt: "商品名で検索")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingPaywall = true } label: {
                    Label(subscriptions.hasEntitlement ? "登録状況" : "プロプランを見る", systemImage: "person.crop.circle")
                }
                .accessibilityIdentifier("inventory-plan")
            }
        }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .task(id: scenePhase) {
            guard scenePhase == .active, !updatingReminder else { return }
            let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
            guard !Task.isCancelled, !updatingReminder else { return }
            reminderScheduled = requests.contains { $0.identifier == reminderID }
        }
    }

    private func updateReminder() async {
        defer { updatingReminder = false }
        reminderNotice = nil
        let center = UNUserNotificationCenter.current()
        if reminderScheduled {
            center.removePendingNotificationRequests(withIdentifiers: [reminderID])
            reminderScheduled = false
            return
        }
        do {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                reminderNotice = "通知が許可されていません。設定でフリマ台帳の通知を許可してください。"
                return
            }
            let content = UNMutableNotificationContent()
            content.title = "在庫を見直す"
            content.body = "出品中の商品や発送・評価待ちの取引を確認しましょう。"
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 24 * 60 * 60, repeats: false)
            try await center.add(UNNotificationRequest(identifier: reminderID, content: content, trigger: trigger))
            reminderScheduled = true
            reminderNotice = "24時間後の通知を設定しました。"
        } catch {
            reminderNotice = "通知を設定できませんでした。もう一度お試しください。"
        }
    }

    private func daysInStock(_ item: Item, asOf date: Date) -> Int {
        Ledger.daysInStock(since: item.createdAt, asOf: date)
    }
}

private enum EditorScreen: Identifiable {
    case add, item(Item), sale(Item), quickSale, defaults

    var id: String {
        switch self {
        case .add: "add"
        case .quickSale: "quick-sale"
        case .item: "item"
        case .sale: "sale"
        case .defaults: "defaults"
        }
    }
}

private struct MonthView: View {
    let sales: [Sale]
    let sell: () -> Void
    @State private var month = Ledger.calendar.startOfDay(for: .now)

    var body: some View {
        let calendar = Ledger.calendar
        let hasSales = sales.contains { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
        let totals = Ledger.monthlyTotals(sales, containing: month)
        let earliest = sales.map(\.date).min() ?? month
        let parts = calendar.dateComponents([.year, .month], from: month)
        List {
            HStack {
                Button { moveMonth(-1) } label: {
                    Label("前月", systemImage: "chevron.left").labelStyle(.iconOnly)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.borderless)
                .disabled(calendar.compare(earliest, to: month, toGranularity: .month) != .orderedAscending)
                Spacer()
                Text(verbatim: "\(parts.year ?? 0)年\(parts.month ?? 0)月")
                Spacer()
                Button { moveMonth(1) } label: {
                    Label("翌月", systemImage: "chevron.right").labelStyle(.iconOnly)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.borderless)
                .disabled(calendar.compare(month, to: .now, toGranularity: .month) != .orderedAscending)
            }
            if hasSales {
                DisclosureGroup {
                    LabeledContent("売上", value: yenText(totals.sales))
                    LabeledContent("手数料", value: yenText(totals.fees))
                    LabeledContent("送料", value: yenText(totals.shipping))
                    LabeledContent("仕入れ値", value: yenText(totals.cost))
                    LabeledContent("梱包費", value: yenText(totals.packing))
                } label: {
                    ProfitAmount(title: "利益", amount: totals.profit)
                }
            } else {
                Text("この月の売上はありません")
                if calendar.isDate(month, equalTo: .now, toGranularity: .month) {
                    Button("売れた商品を記録", action: sell)
                }
            }
        }
        .navigationTitle("月次集計")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func moveMonth(_ offset: Int) {
        let calendar = Ledger.calendar
        if let start = calendar.dateInterval(of: .month, for: month)?.start,
           let next = calendar.date(byAdding: .month, value: offset, to: start) {
            month = next
        }
    }
}

private struct BreakdownRow: View {
    let title: String
    let amount: Int
    let share: String

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(yenText(amount))
                .monospacedDigit()
            Text(share)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(minWidth: 52, alignment: .trailing)
        }
        .font(.subheadline)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(title)、\(yenText(amount))、売上比\(share)"))
    }
}

private struct SummaryMetricCard: View {
    let title: String
    let value: String
    let change: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.weight(.semibold))
                .monospacedDigit()
            Text(change)
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(title)、\(value)、\(change)"))
    }
}
