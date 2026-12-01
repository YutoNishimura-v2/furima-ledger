import Charts
import LedgerDomain
import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct YearView: View {
    @Environment(SubscriptionStore.self) private var subscriptions
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @State private var year = Ledger.calendar.component(.year, from: .now)
    @State private var showingMonths = true
    @State private var showingPaywall = false
    @State private var exportingCSV = false
    @State private var csvDocument: LedgerCSV?
    @State private var exportNotice: String?
    private let exportDestination = "year-export"
    let items: [Item]
    let add: () -> Void
    let sell: () -> Void

    var body: some View {
        ScrollViewReader { scroll in
            List {
                report {
                    withAnimation { scroll.scrollTo(exportDestination, anchor: .top) }
                }
            }
        }
        .navigationTitle("年間集計")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPaywall) { PaywallView(fromAnnualReport: true) }
        .fileExporter(isPresented: $exportingCSV, document: csvDocument,
                      contentType: .commaSeparatedText, defaultFilename: csvDocument?.filename ?? "フリマ台帳") { result in
            if case .failure(let error) = result, (error as? CocoaError)?.code != .userCancelled {
                exportNotice = "書き出せませんでした。別の保存先を選び、もう一度お試しください。"
            }
            csvDocument = nil
        }
    }

    private func report(jumpToExport: @escaping () -> Void) -> some View {
        let sales = items.compactMap(\.sale)
        let calendar = Ledger.calendar
        let currentYear = calendar.component(.year, from: .now)
        let years = Set(sales.map { calendar.component(.year, from: $0.date) }).union([currentYear])
        let isPro = subscriptions.plan.allowsProFeatures
        let selectedYear = isPro && years.contains(year) ? year : currentYear
        let months = Ledger.yearlyMonthlyTotals(sales, year: selectedYear)
        let total = Totals.sum(months)
        let hasSales = total.count > 0
        let margin = Ledger.shareText(Ledger.roundTenthsPercent(total.profit, of: total.sales))
        let soldExportCount = items.filter {
            Ledger.includesInYearExport(status: $0.status, soldAt: $0.sale?.date, year: selectedYear)
        }.count
        return Group {
            if isPro {
                Picker("集計年", selection: Binding(get: { selectedYear }, set: { year = $0 })) {
                    ForEach(years.sorted(by: >), id: \.self) {
                        Text(verbatim: "\($0)年").tag($0)
                    }
                }
                .accessibilityValue(Text(verbatim: "\(selectedYear)年"))
                .accessibilityIdentifier("year-picker")
                .accessibilityValue("\(selectedYear)年")
            } else {
                LabeledContent("集計年", value: "\(selectedYear)年")
            }
            Button(action: jumpToExport) {
                Label("書き出し欄へ移動", systemImage: "arrow.down")
            }
            .accessibilityIdentifier("year-export-link")
            Section {
                ProfitAmount(title: "年間の利益", amount: total.profit)
                    .accessibilityIdentifier("year-profit")
                DisclosureGroup("年間集計の内訳") {
                    LabeledContent("売上", value: yenText(total.sales))
                    LabeledContent("利益率", value: margin)
                    LabeledContent("件数", value: "\(total.count)件")
                    LabeledContent("総費用", value: yenText(total.expenses))
                    LabeledContent("手数料", value: yenText(total.fees))
                    LabeledContent("送料", value: yenText(total.shipping))
                    LabeledContent("仕入れ値", value: yenText(total.cost))
                    LabeledContent("梱包費", value: yenText(total.packing))
                }
            } footer: {
                Text("副収入に関するルールは、個々の状況によって異なります。")
            }
            Section("月ごとの利益（円）") {
                if hasSales {
                    MonthlyProfitChart(months: months)
                        .id(selectedYear)
                } else {
                    Text("この年の売上はありません")
                    Button("売れた商品を記録", action: sell)
                }
            }
            Section {
                DisclosureGroup("月別の売上・総費用・利益", isExpanded: $showingMonths) {
                    ForEach(months.indices, id: \.self) { index in
                        let totals = months[index]
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(index + 1)月").font(.headline)
                            LabeledContent("売上", value: yenText(totals.sales))
                            LabeledContent("総費用", value: yenText(totals.expenses))
                            LabeledContent("利益", value: yenText(totals.profit))
                        }
                    }
                }
            }
            Section {
                if items.isEmpty {
                    Text("書き出せる商品がありません")
                        .id(exportDestination)
                    Button("商品を追加", action: add)
                } else if isPro {
                    Button {
                        exportCSV(.sold(year: selectedYear))
                    } label: {
                        // verbatim: a localized Int interpolation groups digits ("2,026年").
                        Label {
                            Text(verbatim: "\(selectedYear)年の売却済みCSVを書き出す（\(soldExportCount)件）")
                        } icon: {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .frame(minHeight: 44)
                    }
                    .disabled(soldExportCount == 0)
                    .id(exportDestination)
                    .accessibilityIdentifier("year-export-sold")
                    Button {
                        exportCSV(.allItems)
                    } label: {
                        Label("全商品のCSVを書き出す（\(items.count)件）", systemImage: "square.and.arrow.up")
                            .frame(minHeight: 44)
                    }
                    if let exportNotice { Text(exportNotice).foregroundStyle(.red) }
                } else {
                    Button("年間集計・CSVのプランを見る") { showingPaywall = true }
                        .frame(minHeight: 44)
                        .id(exportDestination)
                }
            } header: {
                Text("書き出し")
            } footer: {
                if !items.isEmpty {
                    Text("年別CSVは売却済みのみ、全商品のCSVは在庫や取引取消・返品も含みます。")
                }
            }
        }
    }

    private func exportCSV(_ scope: LedgerCSV.Scope) {
        guard subscriptions.plan.allowsProFeatures else {
            showingPaywall = true
            return
        }
        exportNotice = nil
        csvDocument = LedgerCSV(items: items, defaults: Defaults(data: defaultsData), scope: scope)
        exportingCSV = true
    }
}

/// Monthly profit bars whose month labels sit on the bar centers, with the selected month's amount in yen.
private struct MonthlyProfitChart: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var selection: Int?
    let months: [Totals]

    var body: some View {
        let month = selection ?? (months.firstIndex { $0.count > 0 } ?? 0) + 1
        let profit = months[month - 1].profit
        let axisMonths = textSize.isAccessibilitySize ? [1.0, 5.0, 9.0] : [1.0, 3.0, 5.0, 7.0, 9.0, 11.0]
        Group {
            VStack(alignment: .leading, spacing: 12) {
                Text("\(month)月の利益 \(yenText(profit))")
                    .font(.headline)
                    .monospacedDigit()
                    .accessibilityLabel(Text("\(month)月の利益、\(spokenProfit(profit))"))
                    .accessibilityIdentifier("year-selected-profit")
                Chart {
                    ForEach(months.indices, id: \.self) { index in
                        let number = index + 1
                        let amount = months[index].profit
                        BarMark(x: .value("月", Double(number)), y: .value("利益", amount))
                            .foregroundStyle(Color.accentColor)
                            .accessibilityLabel(Text("\(number)月"))
                            .accessibilityValue(Text(spokenProfit(amount)))
                    }
                    RuleMark(x: .value("月", Double(month)))
                        .foregroundStyle(Color.primary)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                        .accessibilityHidden(true)
                }
                .chartXScale(domain: 0.5...12.5, range: .plotDimension(padding: 0))
                .chartXAxis {
                    AxisMarks(values: axisMonths) { value in
                        AxisValueLabel(centered: false, anchor: .top) {
                            if let number = value.as(Double.self) { Text("\(Int(number))月") }
                        }
                    }
                }
                .chartOverlay { proxy in
                    GeometryReader { geometry in
                        Color.clear
                            .contentShape(Rectangle())
                            .gesture(SpatialTapGesture().onEnded { tap in
                                guard let plotFrame = proxy.plotFrame else { return }
                                let plot = geometry[plotFrame]
                                guard plot.contains(tap.location),
                                      let value = proxy.value(atX: tap.location.x - plot.minX, as: Double.self)
                                else { return }
                                let number = Int(value.rounded())
                                if months.indices.contains(number - 1) { selection = number }
                            })
                            .accessibilityHidden(true)
                    }
                }
                .frame(height: 190)
                .accessibilityIdentifier("year-profit-chart")
            }
            Picker("月を選ぶ", selection: Binding(get: { month }, set: { selection = $0 })) {
                ForEach(1...months.count, id: \.self) { number in
                    Text("\(number)月").tag(number)
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("year-month-picker")
        }
    }
}

private struct LedgerCSV: FileDocument {
    enum Scope {
        case allItems
        case sold(year: Int)
    }

    let rows: [[String]]
    let filename: String

    init(items: [Item], defaults: Defaults, scope: Scope) {
        let exportItems: [Item]
        switch scope {
        case .allItems:
            filename = "フリマ台帳-全商品"
            exportItems = items
        case .sold(let year):
            filename = "フリマ台帳-\(year)年-売却済み"
            exportItems = items.filter {
                Ledger.includesInYearExport(status: $0.status, soldAt: $0.sale?.date, year: year)
            }
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Ledger.calendar
        formatter.timeZone = Ledger.calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"

        rows = [["商品名", "販売先", "状態", "登録日時（日本時間）", "仕入れ値（円）", "出品価格（円）",
                 "売却日時（日本時間）", "売価（円）", "手数料率（%）", "手数料（円）", "配送方法",
                 "送料（円）", "梱包費（円）", "利益（円）", "手数料の扱い"]] + exportItems.map { item in
            let sale = item.recordedSale
            return [
                Ledger.spreadsheetText(item.name),
                Ledger.spreadsheetText(defaults.marketplaceTitle(for: item.marketplaceKey)),
                item.status.title, formatter.string(from: item.createdAt),
                String(item.purchaseCost), String(item.listingPrice),
                sale.map { formatter.string(from: $0.date) } ?? "",
                sale.map { String($0.price) } ?? "",
                sale?.feeRate.map(Ledger.rateText) ?? "",
                sale.map { String($0.fee) } ?? "",
                item.shippingMethod?.title ?? "",
                sale.map { String($0.shipping) } ?? "",
                sale.map { String($0.packing) } ?? "",
                item.sale.map { String($0.profit) } ?? "",
                sale?.rounding == .estimatedDown && sale?.actualFee == nil ? "概算" : "",
            ]
        }
    }

    static var readableContentTypes: [UTType] { [.commaSeparatedText] }

    init(configuration: ReadConfiguration) throws {
        throw CocoaError(.fileReadUnsupportedScheme)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Ledger.csvData(rows: rows))
    }
}
