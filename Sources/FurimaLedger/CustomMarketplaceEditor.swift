import LedgerDomain
import SwiftUI

@MainActor
struct CustomMarketplaceEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SubscriptionStore.self) private var subscriptions
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @State private var name: String
    @State private var rate: String?
    @State private var effectiveDate = Date.now
    @State private var costs: [String: String]
    @State private var notice: String?
    private let marketplace: CustomMarketplace?

    init(marketplace: CustomMarketplace? = nil) {
        self.marketplace = marketplace
        _name = State(initialValue: marketplace?.name ?? "")
        _costs = State(initialValue: marketplace?.costs.mapValues { String($0) } ?? [:])
    }

    var body: some View {
        Form {
            if subscriptions.plan.allowsProFeatures {
                TextField("販売先の名前", text: $name)
                NumberField(title: "手数料率（%）", value: Binding(
                    get: {
                        let defaults = Defaults(data: defaultsData)
                        return rate ?? marketplace.flatMap { defaults.feeRule(for: $0.id, on: effectiveDate)?.rate }
                            .map(Ledger.rateText) ?? ""
                    },
                    set: { rate = $0 }
                ), keyboard: .decimalPad)
                if marketplace == nil || rate != nil {
                    DatePicker("適用開始日", selection: $effectiveDate, displayedComponents: .date)
                        .environment(\.timeZone, Ledger.calendar.timeZone)
                }
                Section {
                    ForEach(ShippingMethod.allCases) { method in
                        let key = method.rawValue
                        YenField(title: method.title, value: Binding(
                            get: { costs[key] ?? "" }, set: { costs[key] = $0 }
                        ))
                    }
                } header: {
                    Text("送料の初期値（円）")
                } footer: {
                    Text("空欄の場合は初期値を使います。")
                }
                if let notice { Text(notice).foregroundStyle(.red) }
            } else {
                Text("カスタム販売先の設定にはプロプランが必要です。")
            }
        }
        .navigationTitle(marketplace == nil ? "販売先を追加" : "販売先を編集")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存", action: save).disabled(!subscriptions.plan.allowsProFeatures)
            }
        }
    }

    private func save() {
        guard subscriptions.plan.allowsProFeatures else { return }
        let parsedRate = rate.flatMap(Ledger.rate)
        guard let name = Ledger.itemName(name),
              (marketplace != nil && rate == nil) || parsedRate != nil else {
            notice = "販売先の名前と手数料率（0〜100%、小数第2位まで）を入力してください。"
            return
        }
        var presets: [String: Int] = [:]
        for method in ShippingMethod.allCases {
            let input = costs[method.rawValue] ?? ""
            if input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
            guard let cost = Ledger.yen(input) else {
                notice = "送料は0円以上の整数で入力してください。"
                return
            }
            presets[method.rawValue] = cost
        }
        var defaults = Defaults(data: defaultsData)
        var markets = defaults.customMarketplaces ?? []
        var updated = CustomMarketplace(name: name, rate: marketplace?.rate, costs: presets)
        if let marketplace, let index = markets.firstIndex(where: { $0.id == marketplace.id }) {
            updated.id = marketplace.id
            markets[index] = updated
        } else {
            markets.append(updated)
        }
        defaults.customMarketplaces = markets
        if let parsedRate { defaults.setRate(parsedRate, for: updated.id, effectiveOn: effectiveDate) }
        guard let data = try? JSONEncoder().encode(defaults) else {
            notice = saveError
            return
        }
        defaultsData = data
        dismiss()
    }
}
