import Charts
import LedgerDomain
import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct YearView: View {
    @Environment(SubscriptionStore.self) private var subscriptions
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @State private var year = Ledger.calendar.component(.year, from: .now)
    @State private var showingPaywall = false
    @State private var exportingCSV = false
    @State private var csvDocument: LedgerCSV?
    @State private var exportNotice: String?
    let items: [Item]
    let add: () -> Void
    let sell: () -> Void

    var body: some View {
        List {
            if subscriptions.plan.allowsProFeatures {
                report
            } else {
                Button("年間集計・CSVのプランを見る") { showingPaywall = true }
                    .frame(minHeight: 44)
            }
        }
        .navigationTitle("年間集計")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPaywall) { PaywallView(fromAnnualReport: true) }
        .fileExporter(isPresented: $exportingCSV, document: csvDocument,
                      contentType: .commaSeparatedText, defaultFilename: "フリマ台帳") { result in
            if case .failure(let error) = result, (error as? CocoaError)?.code != .userCancelled {
                exportNotice = "書き出せませんでした。別の保存先を選び、もう一度お試しください。"
            }
            csvDocument = nil
        }
    }

    private var report: some View {
        let sales = items.compactMap(\.sale)
        let calendar = Ledger.calendar
        let currentYear = calendar.component(.year, from: .now)
        let years = Set(sales.map { calendar.component(.year, from: $0.date) }).union([currentYear])
        let selectedYear = years.contains(year) ? year : currentYear
        let hasSales = sales.contains { calendar.component(.year, from: $0.date) == selectedYear }
        let summary = Ledger.yearlyTotals(sales, year: selectedYear)
        return Group {
            Picker("集計年", selection: Binding(get: { selectedYear }, set: { year = $0 })) {
                ForEach(years.sorted(by: >), id: \.self) {
                    Text(verbatim: "\($0)年").tag($0)
                }
            }
            Section {
                DisclosureGroup {
                    LabeledContent("売上", value: yenText(summary.total.sales))
                    LabeledContent("手数料", value: yenText(summary.total.fees))
                    LabeledContent("送料", value: yenText(summary.total.shipping))
                    LabeledContent("仕入れ値", value: yenText(summary.total.cost))
                    LabeledContent("梱包費", value: yenText(summary.total.packing))
                } label: {
                    ProfitAmount(title: "年間の利益", amount: summary.total.profit)
                }
            } footer: {
                Text("副収入に関するルールは、個々の状況によって異なります。")
            }
            Section("月ごとの利益（円）") {
                if hasSales {
                    Chart(Array(summary.monthlyProfit.indices), id: \.self) { index in
                        let month = index + 1
                        let profit = summary.monthlyProfit[index]
                        BarMark(
                            x: .value("月", Double(month)),
                            y: .value("利益", profit)
                        )
                        .foregroundStyle(Color.accentColor)
                        .accessibilityLabel(Text("\(month)月"))
                        .accessibilityValue(Text(spokenProfit(profit)))
                    }
                    .chartXScale(domain: 0.5...12.5)
                    .chartXAxis {
                        AxisMarks(values: [1.0, 3.0, 5.0, 7.0, 9.0, 12.0]) { value in
                            AxisValueLabel {
                                if let month = value.as(Double.self) { Text("\(Int(month))月") }
                            }
                        }
                    }
                    .frame(minHeight: 190)
                    .accessibilityIdentifier("year-profit-chart")
                } else {
                    Text("この年の売上はありません")
                    Button("売れた商品を記録", action: sell)
                }
            }
            Section {
                if items.isEmpty {
                    Text("書き出せる商品がありません")
                    Button("商品を追加", action: add)
                } else {
                    Button {
                        exportNotice = nil
                        csvDocument = LedgerCSV(items: items, defaults: Defaults(data: defaultsData))
                        exportingCSV = true
                    } label: {
                        Label("全商品のCSVを書き出す", systemImage: "square.and.arrow.up")
                            .frame(minHeight: 44)
                    }
                    if let exportNotice { Text(exportNotice).foregroundStyle(.red) }
                }
            } header: {
                Text("書き出し")
            } footer: {
                if !items.isEmpty {
                    Text("集計年にかかわらず、全商品を出力します。")
                }
            }
        }
    }
}

private struct LedgerCSV: FileDocument {
    let rows: [[String]]

    init(items: [Item], defaults: Defaults) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Ledger.calendar
        formatter.timeZone = Ledger.calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"

        rows = [["商品名", "販売先", "状態", "登録日時（日本時間）", "仕入れ値（円）", "出品価格（円）",
                 "売却日時（日本時間）", "売価（円）", "手数料率（%）", "手数料（円）", "配送方法",
                 "送料（円）", "梱包費（円）", "利益（円）"]] + items.map { item in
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
