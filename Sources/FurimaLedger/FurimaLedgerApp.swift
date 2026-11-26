import LedgerDomain
import OSLog
import SwiftData
import SwiftUI

@main
@MainActor
struct FurimaLedgerApp: App {
    @State private var subscriptions = SubscriptionStore()
    @Environment(\.scenePhase) private var scenePhase
    private let container: ModelContainer?

    init() {
        do {
            container = try Self.makeContainer()
        } catch {
            container = nil
            let failureCode = (error as NSError).code
            Logger(subsystem: "app.furimaledger.ios", category: "storage")
                .error("台帳を開けません。 \(failureCode, privacy: .private)")
        }
    }

    private static func makeContainer() throws -> ModelContainer {
        let container = try ModelContainer(
            for: Item.self, configurations: ModelConfiguration(
                isStoredInMemoryOnly: ScreenshotDemo.enabled, cloudKitDatabase: .none
            )
        )
        if ScreenshotDemo.enabled { try ScreenshotDemo.seed(container.mainContext) }
        return container
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                HomeView()
                    .preferredColorScheme(ScreenshotDemo.colorScheme)
                    .defaultAppStorage(ScreenshotDemo.defaults)
                    .modelContainer(container)
                    .environment(subscriptions)
                    .environment(\.locale, Locale(identifier: "ja_JP"))
                    .task(id: scenePhase) {
                        guard !ScreenshotDemo.enabled else { return }
                        subscriptions.startListening()
                        if scenePhase == .active { await subscriptions.refreshEntitlement() }
                    }
            } else {
                ContentUnavailableView(
                    "台帳を開けません", systemImage: "exclamationmark.circle",
                    description: Text("空き容量を確認し、アプリを開き直してください。")
                )
            }
        }
    }
}

@Model
final class Item {
    var name: String
    var purchaseCost: Int
    var listingPrice: Int
    var marketplaceKey: String
    var statusKey: String
    var createdAt = Date.now
    @Attribute(.externalStorage) var photoData: Data?
    var soldAt: Date?
    var salePrice: Int?
    var feeRate: Int?
    var shippingKey: String?
    var shippingCost: Int?
    var feeRoundingKey: String?
    var feeEffectiveFrom: Int?
    var actualFee: Int?
    var isSample: Bool?
    var shippingWasEntered: Bool?
    var packingCost: Int?

    init(name: String, purchaseCost: Int, listingPrice: Int, marketplaceKey: String, status: ItemStatus) {
        self.name = name
        self.purchaseCost = purchaseCost
        self.listingPrice = listingPrice
        self.marketplaceKey = marketplaceKey
        statusKey = status.rawValue
    }

    var status: ItemStatus { ItemStatus(rawValue: statusKey) ?? .inStock }
    var shippingMethod: ShippingMethod? {
        shippingKey.flatMap(ShippingMethod.init(rawValue:)).map {
            Self.shippingMethod($0, for: shippingCost ?? 0)
        }
    }

    static func shippingMethod(_ method: ShippingMethod, for amount: Int) -> ShippingMethod {
        method == .none && amount > 0 ? .other : method
    }

    var ledgerRowLabel: String {
        let price = (salePrice ?? listingPrice).formatted(.number.locale(Locale(identifier: "ja_JP")))
        let profit = sale.map { spokenProfit($0.profit) } ?? "集計対象外"
        return "\(name)、\(status.title)、価格\(price)円、利益\(profit)"
    }

    var sale: Sale? {
        status == .sold ? recordedSale : nil
    }

    var recordedSale: Sale? {
        guard let soldAt, let salePrice, let shippingMethod, let shippingCost else {
            return nil
        }
        return Sale(date: soldAt, price: salePrice, feeRate: feeRate, method: shippingMethod,
                    manualCost: shippingCost, cost: purchaseCost,
                    packing: packingCost ?? 0,
                    rounding: feeRoundingKey.flatMap(FeeRounding.init(rawValue:)) ?? .down,
                    effectiveFrom: feeEffectiveFrom, actualFee: actualFee, restoring: true)
    }

    func record(_ sale: Sale, method: ShippingMethod) {
        statusKey = ItemStatus.sold.rawValue
        soldAt = sale.date
        salePrice = sale.price
        feeRate = sale.feeRate
        feeRoundingKey = sale.rounding.rawValue
        feeEffectiveFrom = sale.effectiveFrom
        actualFee = sale.actualFee
        shippingKey = method.rawValue
        shippingCost = sale.shipping
        packingCost = sale.packing
    }
}

struct Defaults: Codable {
    var rates: [String: Int] = [:]
    var costs: [String: Int] = [:]
    var datedRates: [String: [FeeRule]]?
    // Optional so saved defaults from earlier versions still decode.
    var customMarketplaces: [CustomMarketplace]?

    static let storageKey = "ledgerDefaults"

    init(data: Data) {
        self = (try? JSONDecoder().decode(Self.self, from: data)) ?? Defaults()
    }

    private init() {}

    func feeRule(for key: String, on date: Date) -> FeeRule? {
        if let rule = FeeRule.applicable(datedRates?[key] ?? [], on: date) { return rule }
        // Earlier app versions saved an undated user preference.
        if let rate = rates[key] ?? customMarketplace(for: key)?.rate {
            return FeeRule(effectiveFrom: 0, rate: rate, rounding: .unconfirmed)
        }
        guard let market = Marketplace(rawValue: key) else { return nil }
        return FeeRule.applicable(FeeRule.official[market] ?? [], on: date)
    }

    mutating func setRate(_ rate: Int, for key: String, effectiveOn date: Date) {
        var history = datedRates ?? [:]
        let day = FeeRule.dayKey(date)
        var entries = history[key] ?? []
        entries.removeAll { $0.effectiveFrom == day }
        entries.append(FeeRule(effectiveFrom: day, rate: rate, rounding: .unconfirmed))
        history[key] = entries
        datedRates = history
    }

    func cost(for method: ShippingMethod) -> Int {
        costs[method.rawValue] ?? method.sampleCost
    }

    func costLabel(for method: ShippingMethod) -> String {
        costs[method.rawValue] == nil ? "目安" : "設定値"
    }

    func customMarketplace(for key: String) -> CustomMarketplace? {
        customMarketplaces?.first { $0.id == key }
    }

    func marketplaceTitle(for key: String) -> String {
        Marketplace(rawValue: key)?.title ?? customMarketplace(for: key)?.name ?? "販売先不明"
    }
}

struct CustomMarketplace: Codable, Identifiable {
    var id = UUID().uuidString
    var name: String
    var rate: Int?
    var costs: [String: Int]
}

func yenText(_ amount: Int) -> String {
    amount.formatted(.currency(code: "JPY").locale(Locale(identifier: "ja_JP")))
}

func spokenProfit(_ amount: Int) -> String {
    let sign = amount < 0 ? "マイナス" : amount > 0 ? "プラス" : ""
    return "\(sign)\(abs(amount).formatted(.number.locale(Locale(identifier: "ja_JP"))))円"
}

struct ProfitAmount: View {
    let title: String
    let amount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline)
            Text(amount > 0 ? "+\(yenText(amount))" : yenText(amount))
                .font(.largeTitle.weight(.semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.25)
                .lineLimit(1)
                .padding(.vertical, 2)
                .foregroundStyle(amount < 0 ? Color.red : Color.primary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(title)、\(spokenProfit(amount))"))
    }
}

func saveLedger(_ context: ModelContext) -> Bool {
    do {
        try context.save()
        return true
    } catch {
        context.rollback()
        return false
    }
}

let saveError = "保存できませんでした。空き容量を確認して、もう一度お試しください。"
