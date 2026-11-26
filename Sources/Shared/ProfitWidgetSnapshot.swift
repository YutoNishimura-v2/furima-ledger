import Foundation

struct ProfitWidgetSnapshot: Codable, Equatable {
    static let kind = "MonthlyProfit"

    let monthStart: Date
    let monthEnd: Date
    let profit: Int
    let entitledUntil: Date

    static var fileURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.app.furimaledger.ios")?
            .appendingPathComponent("monthly-profit.json")
    }

    func profit(at date: Date) -> Int? {
        guard date < entitledUntil, date >= monthStart else { return nil }
        return date < monthEnd ? profit : 0
    }
}
