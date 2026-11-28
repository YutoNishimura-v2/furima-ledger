import LedgerDomain
import SwiftData
import SwiftUI

enum ScreenshotDemo {
    private enum SeedError: Error {
        case invalidSale(itemIndex: Int)
        case invalidInventoryPhoto
    }

    private static func hasArgument(_ argument: String) -> Bool {
        #if DEBUG && targetEnvironment(simulator)
        ProcessInfo.processInfo.arguments.contains(argument)
        #else
        false
        #endif
    }

    static let enabled = hasArgument("--screenshot-demo")
    static let startsEmpty = enabled && hasArgument("--empty-ledger")
    static let showsPaywall = enabled && hasArgument("--screenshot-paywall")
    // Both appearances open the same untouched November ledger, regardless of the CI run date.
    static let inventoryCaptureDate: Date? = enabled && hasArgument("--screenshot-inventory")
        ? Ledger.calendar.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 12))
        : nil
    static let unlocksPro = enabled && !showsPaywall
    static let defaults = enabled
        ? UserDefaults(suiteName: "app.furimaledger.screenshot-demo") ?? .standard
        : .standard
    static var colorScheme: ColorScheme? {
        guard enabled else { return nil }
        return hasArgument("--screenshot-dark") ? .dark : .light
    }

    @MainActor
    static func seed(_ context: ModelContext, now: Date = inventoryCaptureDate ?? .now) throws {
        guard !startsEmpty else { return }
        let calendar = Ledger.calendar
        let names = ["帆布トート", "文庫本セット", "リネンシャツ", "木製トレー", "花瓶",
                     "ステンレスボトル", "革のポーチ", "コーヒーミル", "ニット帽", "陶器のカップ"]
        let markets = Marketplace.allCases
        let monthStart = calendar.dateInterval(of: .month, for: now)!.start
        let currentMonth = calendar.component(.month, from: now)

        for index in 0..<40 {
            let marketplace = markets[index % markets.count]
            let sold = index >= 18
            let name = index < names.count ? names[index] : "\(names[index % names.count]) \(index + 1)"
            let item = Item(name: name, purchaseCost: 500 + index * 40,
                            listingPrice: 2_400 + index * 110, marketplaceKey: marketplace.rawValue,
                            status: sold ? .sold : (index.isMultiple(of: 3) ? .inStock : .listed))
            if inventoryCaptureDate != nil, index == 17 {
                guard let photo = inventoryPhoto, ItemPhoto.preview(photo, maxPixels: 144) != nil else {
                    throw SeedError.invalidInventoryPhoto
                }
                item.photoData = photo
            }
            if sold {
                let offset = (index - 18) % currentMonth
                let date = offset == 0 ? now : calendar.date(byAdding: .month, value: -offset, to: monthStart)!
                item.createdAt = calendar.date(byAdding: .day, value: -10, to: date)!
                let fixtureRate = marketplace == .yahoo ? 500 : 1_000
                guard let sale = Sale(date: date, price: item.listingPrice, feeRate: fixtureRate,
                                      method: .small, manualCost: 210, cost: item.purchaseCost) else {
                    throw SeedError.invalidSale(itemIndex: index)
                }
                item.record(sale, method: .small)
            } else {
                item.createdAt = calendar.date(byAdding: .day, value: -index * 5, to: now)!
            }
            context.insert(item)
        }
        try context.save()
    }
}
