import Foundation

public enum Marketplace: String, CaseIterable, Identifiable {
    case mercari, rakuma, yahoo

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .mercari: "メルカリ"
        case .rakuma: "ラクマ"
        case .yahoo: "Yahoo!フリマ"
        }
    }

}

public enum ItemStatus: String, CaseIterable, Identifiable {
    case inStock, listed, awaitingShipment, awaitingRating, sold, cancelled, returned

    public var isActive: Bool {
        switch self {
        case .inStock, .listed, .awaitingShipment, .awaitingRating: true
        case .sold, .cancelled, .returned: false
        }
    }
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .inStock: "在庫"
        case .listed: "出品中"
        case .awaitingShipment: "発送待ち"
        case .awaitingRating: "評価待ち"
        case .sold: "売却済み"
        case .cancelled: "取引取消"
        case .returned: "返品済み"
        }
    }
}

public enum ShippingMethod: String, CaseIterable, Identifiable {
    case nekopos, yuPacketPost, yuPacketPostMini, compactParcel, parcel60
    case none, other
    case small, parcel

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .small: "小型配送"
        case .parcel: "宅配便"
        case .none: "送料なし"
        case .other: "その他の配送"
        case .nekopos: "ネコポス"
        case .yuPacketPost: "ゆうパケットポスト"
        case .yuPacketPostMini: "ゆうパケットポストmini"
        case .compactParcel: "宅急便コンパクト"
        case .parcel60: "宅急便60サイズ"
        }
    }

    public var sampleCost: Int {
        switch self {
        case .small: 200
        case .parcel: 800
        case .none, .other: 0
        case .nekopos: 210
        case .yuPacketPost: 215
        case .yuPacketPostMini: 180
        case .compactParcel: 450
        case .parcel60: 750
        }
    }
}

public enum Plan {
    case free, pro

    public static let freeActiveItemLimit = 30

    public init(hasEntitlement: Bool) {
        self = hasEntitlement ? .pro : .free
    }

    public var allowsProFeatures: Bool {
        if case .pro = self { return true }
        return false
    }

    public func allowsActiveItem(activeCount: Int) -> Bool {
        switch self {
        case .free: activeCount < Self.freeActiveItemLimit
        case .pro: true
        }
    }
}

public enum FeeRounding: String, Codable {
    case down, nearest, unconfirmed, actualOnly, estimatedDown

    public var title: String {
        switch self {
        case .down: "1円未満切り捨て"
        case .estimatedDown: "手数料は概算"
        case .nearest: "1円未満四捨五入"
        case .unconfirmed: "端数処理は要確認"
        case .actualOnly: "取引ごとの手数料は要確認"
        }
    }

    public func fee(for price: Int, rate: Int) -> Int? {
        let product = price * rate
        switch self {
        case .down, .estimatedDown: return product / Ledger.fullRate
        case .nearest: return (product + Ledger.fullRate / 2) / Ledger.fullRate
        case .unconfirmed:
            return product.isMultiple(of: Ledger.fullRate) ? product / Ledger.fullRate : nil
        case .actualOnly: return nil
        }
    }
}

public struct FeeRule: Codable {
    public let effectiveFrom: Int // YYYYMMDD in JST
    public let rate: Int?
    public let rounding: FeeRounding

    public var rateLabel: String { rate.map { "\(Ledger.rateText($0))%" } ?? "要確認" }

    public init(effectiveFrom: Int, rate: Int?, rounding: FeeRounding) {
        self.effectiveFrom = effectiveFrom
        self.rate = rate
        self.rounding = rounding
    }

    // Initial coverage begins on the review date. Earlier sales need the actual fee.
    public static let official: [Marketplace: [FeeRule]] = [
        .mercari: [FeeRule(effectiveFrom: 20261126, rate: 1000, rounding: .unconfirmed)],
        .rakuma: [FeeRule(effectiveFrom: 20261126, rate: nil, rounding: .unconfirmed)],
        // The advertised rate does not predict transaction fees with tax, shipping, or offers.
        .yahoo: [FeeRule(effectiveFrom: 20261126, rate: 500, rounding: .actualOnly)],
    ]

    public func estimatedFee(for price: Int) -> Int? {
        rate.flatMap { FeeRounding.estimatedDown.fee(for: price, rate: $0) }
    }

    public static func applicable(_ rules: [FeeRule], on date: Date) -> FeeRule? {
        let day = dayKey(date)
        return rules.filter { $0.effectiveFrom <= day }.max { $0.effectiveFrom < $1.effectiveFrom }
    }

    public static func dayKey(_ date: Date) -> Int {
        let parts = Ledger.calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }
}

public enum Ledger {
    public static let minimumSaleYen = 300
    public static let maximumYen = 999_999_999
    public static let fullRate = 10_000
    public static let longUnsoldDays = 30

    public static func itemName(_ input: String) -> String? {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    public static func yen(_ input: String, minimum: Int = 0) -> Int? {
        let normalized = normalize(input)
        guard let value = unsignedInteger(normalized), value >= minimum, value <= maximumYen else {
            return nil
        }
        return value
    }

    public static func rate(_ input: String) -> Int? {
        let parts = normalize(input).split(separator: ".", omittingEmptySubsequences: false)
        guard let first = parts.first, let whole = unsignedInteger(String(first)),
              whole <= 100, parts.count <= 2 else { return nil }
        var fraction = 0
        if parts.count == 2 {
            let digits = String(parts[1])
            guard (1...2).contains(digits.count), let value = unsignedInteger(digits) else { return nil }
            fraction = digits.count == 1 ? value * 10 : value
        }
        let rate = whole * 100 + fraction
        return rate <= fullRate ? rate : nil
    }

    public static func rateText(_ rate: Int) -> String {
        let whole = rate / 100
        let fraction = rate % 100
        if fraction == 0 { return String(whole) }
        if fraction.isMultiple(of: 10) { return "\(whole).\(fraction / 10)" }
        return "\(whole).\(fraction < 10 ? "0" : "")\(fraction)"
    }

    public static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 9 * 3_600)!
        return calendar
    }

    public static func daysInStock(since createdAt: Date, asOf date: Date) -> Int {
        let calendar = calendar
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: createdAt), to: calendar.startOfDay(for: date)
        ).day ?? 0
        return max(0, days)
    }

    public static func monthlySellThrough(_ items: [InventoryRecord], asOf date: Date) -> Double? {
        guard let start = calendar.dateInterval(of: .month, for: date)?.start else { return nil }
        var sold = 0
        var remaining = 0
        for item in items {
            if let soldAt = item.soldAt, soldAt <= date {
                if soldAt >= start { sold += 1 }
            } else if item.createdAt <= date {
                remaining += 1
            }
        }
        let available = sold + remaining
        return available == 0 ? nil : Double(sold) / Double(available)
    }

    public static func monthlyTotals(_ sales: [Sale], containing date: Date) -> Totals {
        guard let month = calendar.dateInterval(of: .month, for: date) else { return Totals() }
        var totals = Totals()
        for sale in sales where sale.date >= month.start && sale.date < month.end {
            totals.add(sale)
        }
        return totals
    }

    public static func yearlyMonthlyTotals(_ sales: [Sale], year: Int) -> [Totals] {
        let calendar = calendar
        var months = Array(repeating: Totals(), count: 12)
        for sale in sales {
            let parts = calendar.dateComponents([.year, .month], from: sale.date)
            guard parts.year == year, let month = parts.month else { continue }
            months[month - 1].add(sale)
        }
        return months
    }

    public static func yearlyTotals(_ sales: [Sale], year: Int) -> (total: Totals, monthlyProfit: [Int]) {
        let months = yearlyMonthlyTotals(sales, year: year)
        let total = Totals.sum(months)
        return (total, months.map(\.profit))
    }

    public static func includesInYearExport(status: ItemStatus, soldAt: Date?, year: Int) -> Bool {
        guard status == .sold, let soldAt else { return false }
        return calendar.component(.year, from: soldAt) == year
    }

    public static func roundHalfAwayFromZero(_ numerator: Int, by denominator: Int) -> Int {
        guard denominator > 0 else { return 0 }
        let magnitude = (2 * abs(numerator) + denominator) / (2 * denominator)
        return magnitude == 0 ? 0 : (numerator < 0 ? -magnitude : magnitude)
    }

    public static func roundTenthsPercent(_ amount: Int, of sales: Int) -> Int? {
        guard sales > 0 else { return nil }
        let magnitude = (2 * abs(amount) * 1_000 + sales) / (2 * sales)
        return magnitude == 0 ? 0 : (amount < 0 ? -magnitude : magnitude)
    }

    public static func shareText(_ tenths: Int?) -> String {
        guard let tenths else { return "—" }
        let magnitude = abs(tenths)
        let sign = tenths < 0 ? "-" : ""
        return "\(sign)\(magnitude / 10).\(magnitude % 10)%"
    }

    public static func periodTitle(period: SummaryPeriod, asOf date: Date) -> String {
        switch period {
        case .month: "\(calendar.component(.month, from: date))月の利益"
        case .year: "\(calendar.component(.year, from: date))年の利益"
        }
    }

    public static func changeText(_ delta: Int, period: SummaryPeriod, unit: String = "円") -> String {
        if delta == 0 { return "変化なし" }
        let prefix = period == .month ? "先月より" : "昨年より"
        let sign = delta > 0 ? "+" : "-"
        let formatted = abs(delta).formatted(.number.locale(Locale(identifier: "ja_JP")))
        return "\(prefix) \(sign)\(formatted)\(unit)"
    }

    public static func periodSummary(_ sales: [Sale], period: SummaryPeriod, asOf date: Date) -> PeriodSummary {
        let currentTotals: Totals
        let previousTotals: Totals
        switch period {
        case .month:
            currentTotals = monthlyTotals(sales, containing: date)
            if let monthStart = calendar.dateInterval(of: .month, for: date)?.start,
               let previousDate = calendar.date(byAdding: .month, value: -1, to: monthStart) {
                previousTotals = monthlyTotals(sales, containing: previousDate)
            } else {
                previousTotals = Totals()
            }
        case .year:
            let currentYear = calendar.component(.year, from: date)
            currentTotals = yearlyTotals(sales, year: currentYear).total
            previousTotals = yearlyTotals(sales, year: currentYear - 1).total
        }
        let current = PeriodTotals(
            sales: currentTotals.sales, cost: currentTotals.cost,
            shipping: currentTotals.shipping, fees: currentTotals.fees,
            packing: currentTotals.packing, profit: currentTotals.profit, count: currentTotals.count
        )
        let previous = PeriodTotals(
            sales: previousTotals.sales, cost: previousTotals.cost,
            shipping: previousTotals.shipping, fees: previousTotals.fees,
            packing: previousTotals.packing, profit: previousTotals.profit, count: previousTotals.count
        )
        let shares = PeriodShares(
            cost: roundTenthsPercent(current.cost, of: current.sales),
            shipping: roundTenthsPercent(current.shipping, of: current.sales),
            fees: roundTenthsPercent(current.fees, of: current.sales),
            packing: roundTenthsPercent(current.packing, of: current.sales)
        )
        let marginTenths = roundTenthsPercent(current.profit, of: current.sales)
        let change = PeriodDelta(
            profit: current.profit - previous.profit,
            sales: current.sales - previous.sales,
            count: current.count - previous.count,
            averageProfit: current.averageProfit - previous.averageProfit,
            expenses: current.expenses - previous.expenses
        )
        return PeriodSummary(
            period: period, current: current, previous: previous,
            shares: shares, marginTenths: marginTenths, change: change
        )
    }

    public static func csvData(rows: [[String]]) -> Data {
        let records = rows.map { row in
            row.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
                .joined(separator: ",")
        }
        return Data(("\u{FEFF}" + records.joined(separator: "\r\n") + "\r\n").utf8)
    }

    public static func spreadsheetText(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters))
        let normalized = trimmed.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? trimmed
        guard let first = normalized.first, "=+-@".contains(first) else { return text }
        return "'" + text
    }

    private static func normalize(_ input: String) -> String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
            .applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? input
    }

    private static func unsignedInteger(_ input: String) -> Int? {
        guard !input.isEmpty, input.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
        return Int(input)
    }
}

public struct InventoryRecord {
    public let createdAt: Date
    public let soldAt: Date?

    public init(createdAt: Date, soldAt: Date?) {
        self.createdAt = createdAt
        self.soldAt = soldAt
    }
}

public struct Sale {
    public let date: Date
    public let price: Int
    public let feeRate: Int?
    public let rounding: FeeRounding
    public let effectiveFrom: Int?
    public let actualFee: Int?
    public let fee: Int
    public let shipping: Int
    public let cost: Int
    public let packing: Int

    public init?(date: Date, price: Int, feeRate: Int?, method: ShippingMethod,
                 presetCost: Int? = nil, manualCost: Int? = nil, cost: Int,
                 packing: Int = 0,
                 rounding: FeeRounding = .down, effectiveFrom: Int? = nil,
                 actualFee: Int? = nil, restoring: Bool = false) {
        let shipping = manualCost ?? presetCost ?? method.sampleCost
        let minimum = restoring ? 1 : Ledger.minimumSaleYen
        guard (minimum...Ledger.maximumYen).contains(price),
              feeRate.map({ (0...Ledger.fullRate).contains($0) }) ?? true,
              let fee = actualFee ?? feeRate.flatMap({ rounding.fee(for: price, rate: $0) }),
              (0...price).contains(fee),
              (0...Ledger.maximumYen).contains(shipping), (0...Ledger.maximumYen).contains(cost),
              (0...Ledger.maximumYen).contains(packing) else { return nil }
        self.date = date
        self.price = price
        self.feeRate = feeRate
        self.rounding = rounding
        self.effectiveFrom = effectiveFrom
        self.actualFee = actualFee
        self.fee = fee
        self.shipping = shipping
        self.cost = cost
        self.packing = packing
    }

    public var profit: Int { price - fee - shipping - cost - packing }
}

public struct Totals {
    public internal(set) var sales = 0
    public internal(set) var fees = 0
    public internal(set) var shipping = 0
    public internal(set) var cost = 0
    public internal(set) var packing = 0
    public internal(set) var profit = 0
    public internal(set) var count = 0

    public var expenses: Int { cost + fees + shipping + packing }

    public static func sum(_ months: [Totals]) -> Totals {
        months.reduce(into: Totals()) { $0.add($1) }
    }

    private mutating func add(_ totals: Totals) {
        sales += totals.sales
        fees += totals.fees
        shipping += totals.shipping
        cost += totals.cost
        packing += totals.packing
        profit += totals.profit
        count += totals.count
    }

    fileprivate mutating func add(_ sale: Sale) {
        sales += sale.price
        fees += sale.fee
        shipping += sale.shipping
        cost += sale.cost
        packing += sale.packing
        profit += sale.profit
        count += 1
    }
}

public enum SummaryPeriod: String, CaseIterable, Identifiable, Equatable {
    case month, year

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .month: "今月"
        case .year: "今年"
        }
    }
}

public struct PeriodTotals: Equatable {
    public let sales: Int
    public let cost: Int
    public let shipping: Int
    public let fees: Int
    public let packing: Int
    public let expenses: Int
    public let profit: Int
    public let count: Int
    public let averageProfit: Int

    public init(sales: Int = 0, cost: Int = 0, shipping: Int = 0, fees: Int = 0,
                packing: Int = 0, profit: Int = 0, count: Int = 0) {
        self.sales = sales
        self.cost = cost
        self.shipping = shipping
        self.fees = fees
        self.packing = packing
        self.expenses = fees + shipping + packing
        self.profit = profit
        self.count = count
        self.averageProfit = count == 0 ? 0 : Ledger.roundHalfAwayFromZero(profit, by: count)
    }
}

public struct PeriodShares: Equatable {
    public let cost: Int?
    public let shipping: Int?
    public let fees: Int?
    public let packing: Int?
}

public struct PeriodDelta: Equatable {
    public let profit: Int
    public let sales: Int
    public let count: Int
    public let averageProfit: Int
    public let expenses: Int
}

public struct PeriodSummary: Equatable {
    public let period: SummaryPeriod
    public let current: PeriodTotals
    public let previous: PeriodTotals
    public let shares: PeriodShares
    public let marginTenths: Int?
    public let change: PeriodDelta

    public var costShareText: String { Ledger.shareText(shares.cost) }
    public var shippingShareText: String { Ledger.shareText(shares.shipping) }
    public var feesShareText: String { Ledger.shareText(shares.fees) }
    public var packingShareText: String { Ledger.shareText(shares.packing) }
    public var marginText: String { Ledger.shareText(marginTenths) }
    public var marginChipText: String { "利益率 \(marginText)" }
}
