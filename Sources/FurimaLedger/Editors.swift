import LedgerDomain
import Photos
import PhotosUI
import SwiftData
import SwiftUI
import UIKit

@MainActor
struct ItemEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var photoAccess = PHAuthorizationStatus.notDetermined
    @Environment(SubscriptionStore.self) private var subscriptions
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @State private var name: String
    @State private var purchase: String
    @State private var listing: String
    @State private var marketplaceKey: String
    @State private var status: ItemStatus
    @State private var photoData: Data?
    @State private var photoSelection: PhotosPickerItem?
    @State private var photoNotice: String?
    @State private var showingPaywall = false
    @State private var draftForSale: Item?
    @State private var notice: String?
    private let item: Item?
    private let onDone: () -> Void

    init(item: Item? = nil, onDone: @escaping () -> Void) {
        self.item = item
        self.onDone = onDone
        _name = State(initialValue: item?.name ?? "")
        _purchase = State(initialValue: item.map { String($0.purchaseCost) } ?? "")
        _listing = State(initialValue: item.map { String($0.listingPrice) } ?? "")
        _marketplaceKey = State(initialValue: item?.marketplaceKey ?? Marketplace.mercari.rawValue)
        _status = State(initialValue: item?.status ?? .inStock)
        _photoData = State(initialValue: item?.photoData)
    }

    var body: some View {
        Form {
            TextField("商品名", text: $name)
            YenField(title: "仕入れ値（円）", value: $purchase)
            YenField(title: "出品価格（円）", value: $listing)
            Picker("販売先", selection: $marketplaceKey) {
                ForEach(Marketplace.allCases) { Text($0.title).tag($0.rawValue) }
                let defaults = Defaults(data: defaultsData)
                if subscriptions.plan.allowsProFeatures {
                    ForEach(defaults.customMarketplaces ?? []) { Text($0.name).tag($0.id) }
                }
                if Marketplace(rawValue: marketplaceKey) == nil,
                   !subscriptions.plan.allowsProFeatures || defaults.customMarketplace(for: marketplaceKey) == nil {
                    Text(defaults.marketplaceTitle(for: marketplaceKey)).tag(marketplaceKey)
                }
            }
            Picker("状態", selection: $status) {
                ForEach([ItemStatus.inStock, .listed, .awaitingShipment, .awaitingRating, .sold], id: \.self) {
                    Text($0.title).tag($0)
                }
            }
            Section("商品写真（任意）") {
                ItemThumbnail(data: photoData)
                PhotosPicker(selection: $photoSelection, matching: .images) {
                    Label(photoData == nil ? "写真を選ぶ" : "写真を変更", systemImage: "photo")
                }
                if photoSelection != nil {
                    ProgressView("写真を読み込み中")
                } else if photoData != nil {
                    Button("写真を外す", role: .destructive) {
                        photoData = nil
                        photoNotice = nil
                    }
                }
                if photoAccess == .denied || photoAccess == .restricted {
                    Text("写真の使用が許可されていません。写真を選ぶか、写真なしで保存してください。")
                } else if photoAccess == .limited {
                    Text("写真へのアクセスは限定されています。写真を選ぶか、設定で許可する写真を変更してください。")
                }
                if let photoNotice { Text(photoNotice).foregroundStyle(.red) }
            }
            if let notice {
                Text(notice).foregroundStyle(.red)
            }
        }
        .navigationTitle(item == nil ? "商品を追加" : "商品を編集")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("閉じる", action: onDone) }
            ToolbarItem(placement: .confirmationAction) {
                Button(status == .sold ? "売却へ" : "保存", action: submit)
                    .disabled(photoSelection != nil)
            }
        }
        .navigationDestination(item: $draftForSale) { draft in
            SaleEditor(item: draft, existingItem: item, onDone: onDone)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { photoAccess = PHPhotoLibrary.authorizationStatus(for: .readWrite) }
        }
        .task(id: photoSelection) {
            guard let selection = photoSelection else { return }
            await loadPhoto(selection)
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView(fromItemLimit: true)
        }
    }

    private func loadPhoto(_ selection: PhotosPickerItem) async {
        photoNotice = nil
        let photo = try? await selection.loadTransferable(type: ItemPhoto.self)
        guard !Task.isCancelled, photoSelection == selection else { return }
        if let photo {
            photoData = photo.data
        } else {
            photoNotice = "写真を読み込めませんでした。もう一度選んでください。"
        }
        photoSelection = nil
    }

    private func submit() {
        guard Marketplace(rawValue: marketplaceKey) != nil || marketplaceKey == item?.marketplaceKey ||
                subscriptions.plan.allowsProFeatures else {
            notice = "販売先を選び直してください。"
            return
        }
        guard let name = Ledger.itemName(name), let purchase = Ledger.yen(purchase),
              let listing = Ledger.yen(listing) else {
            notice = "商品名と、円単位の仕入れ値・出品価格を入力してください。"
            return
        }
        if status.isActive, item?.status.isActive != true {
            let stock = ItemStatus.inStock.rawValue
            let listed = ItemStatus.listed.rawValue
            let shipping = ItemStatus.awaitingShipment.rawValue
            let rating = ItemStatus.awaitingRating.rawValue
            let active = FetchDescriptor<Item>(predicate: #Predicate {
                ($0.isSample == nil || $0.isSample == false) &&
                    ($0.statusKey == stock || $0.statusKey == listed || $0.statusKey == shipping || $0.statusKey == rating)
            })
            guard let activeCount = try? context.fetchCount(active) else {
                notice = saveError
                return
            }
            guard subscriptions.plan.allowsActiveItem(activeCount: activeCount) else {
                showingPaywall = true
                return
            }
        }
        let draft = Item(name: name, purchaseCost: purchase, listingPrice: listing,
                         marketplaceKey: marketplaceKey, status: status)
        draft.photoData = photoData
        if status == .sold {
            // Carry unsaved edits into the sale screen so Back leaves the ledger intact.
            draftForSale = draft
            return
        }
        if let item {
            item.name = name
            item.purchaseCost = purchase
            item.listingPrice = listing
            item.marketplaceKey = marketplaceKey
            item.statusKey = status.rawValue
            item.photoData = photoData
        } else {
            context.insert(draft)
        }
        if saveLedger(context) { onDone() } else { notice = saveError }
    }
}

@MainActor
struct SaleEditor: View {
    @Environment(SubscriptionStore.self) private var subscriptions
    @Environment(\.modelContext) private var context
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @State private var name = ""
    @State private var marketplaceKey: String
    @State private var price: String
    @State private var method: ShippingMethod
    @State private var feeRate: String
    @State private var actualFee: String
    @State private var shippingOverride: String?
    @State private var shippingWasEntered: Bool?
    @FocusState private var editingShipping: Bool
    @State private var packing: String
    @State private var purchase = ""
    @State private var notice: String?
    @State private var date: Date
    @State private var showingReversal = false
    @State private var savedForNext = false
    @State private var usesEstimatedFee = false
    @State private var lastShipping: (market: String, method: ShippingMethod, amount: Int)?
    @State private var shippingLookupFailed = false
    private let item: Item?
    private let existingItem: Item?
    private let original: Sale?
    private let onDone: () -> Void

    init(item: Item? = nil, existingItem: Item? = nil, onDone: @escaping () -> Void) {
        self.item = item
        self.existingItem = existingItem
        self.onDone = onDone
        let sale = item?.sale
        original = sale
        _name = State(initialValue: sale == nil ? "" : item?.name ?? "")
        _marketplaceKey = State(initialValue: item?.marketplaceKey ?? Marketplace.mercari.rawValue)
        _price = State(initialValue: sale.map { String($0.price) } ?? item.flatMap {
            $0.listingPrice > 0 ? String($0.listingPrice) : nil
        } ?? "")
        _method = State(initialValue: item?.shippingMethod ?? .none)
        _feeRate = State(initialValue: sale?.feeRate.map(Ledger.rateText) ?? "")
        _actualFee = State(initialValue: sale?.actualFee.map { String($0) } ?? "")
        _shippingOverride = State(initialValue: sale.map { String($0.shipping) })
        _shippingWasEntered = State(initialValue: sale == nil ? false : item?.shippingWasEntered)
        _packing = State(initialValue: sale.flatMap { $0.packing > 0 ? String($0.packing) : nil } ?? "")
        _purchase = State(initialValue: item.map { String($0.purchaseCost) } ?? "")
        _date = State(initialValue: sale?.date ?? .now)
    }

    private var defaults: Defaults { Defaults(data: defaultsData) }
    private var customMarketplace: CustomMarketplace? { defaults.customMarketplace(for: marketplaceKey) }
    private var rule: FeeRule? { defaults.feeRule(for: marketplaceKey, on: date) }
    private var minimumPrice: Int {
        original.map { min($0.price, Ledger.minimumSaleYen) } ?? Ledger.minimumSaleYen
    }

    private var presetCost: Int { presetCost(for: method) }

    private var presetShippingText: String { presetCost == 0 ? "" : String(presetCost) }

    private var shipping: String {
        shippingOverride ?? presetShippingText
    }

    private var usesPresetShipping: Bool { shippingOverride?.isEmpty != false }

    private var shippingCost: Int? {
        usesPresetShipping ? presetCost : Ledger.yen(shipping)
    }

    private var displayedShippingMethod: ShippingMethod {
        shippingCost.map { Item.shippingMethod(method, for: $0) } ?? method
    }

    private func shippingTitle(_ option: ShippingMethod) -> String {
        option == .other ? "手入力" : option.title
    }

    private func presetCost(for option: ShippingMethod) -> Int {
        customMarketplace?.costs[option.rawValue] ?? defaults.cost(for: option)
    }

    private func presetLabel(for option: ShippingMethod) -> String? {
        if (option == .none || option == .other) && presetCost(for: option) == 0 { return nil }
        return customMarketplace?.costs[option.rawValue] != nil ? "設定値" : defaults.costLabel(for: option)
    }

    private var appliedRate: Int? {
        if original != nil { return Ledger.rate(feeRate) }
        return rule?.rate
    }

    private var rounding: FeeRounding {
        original?.rounding ?? rule?.rounding ?? .unconfirmed
    }

    private var requiresActualFee: Bool {
        guard let appliedRate else { return true }
        if rounding == .actualOnly { return true }
        guard let price = Ledger.yen(price, minimum: minimumPrice) else { return false }
        return rounding.fee(for: price, rate: appliedRate) == nil
    }

    private var feeConfirmation: String {
        appliedRate == nil ? "手数料率は要確認" : rounding.title
    }

    private var estimatedFee: Int? {
        guard original == nil, let amount = Ledger.yen(price, minimum: minimumPrice) else { return nil }
        return rule?.estimatedFee(for: amount)
    }

    private var usesFeeEstimate: Bool {
        requiresActualFee && actualFee.isEmpty && usesEstimatedFee && estimatedFee != nil
    }

    private var shippingField: some View {
        LabeledContent {
            TextField(presetCost == 0 ? "0" : presetShippingText, text: Binding(get: { shipping }, set: { value in
                shippingOverride = value
                shippingWasEntered = !value.isEmpty
            }))
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
            .focused($editingShipping)
            .accessibilityLabel("送料（円）")
            .accessibilityIdentifier("sale-shipping")
        } label: {
            Text("送料（円）")
        }
    }

    private var recentShipping: (method: ShippingMethod, amount: Int)? {
        guard let lastShipping, lastShipping.market == marketplaceKey else { return nil }
        return (lastShipping.method, lastShipping.amount)
    }

    private func loadRecentShipping() {
        guard original == nil else { return }
        let market = marketplaceKey
        let sold = ItemStatus.sold.rawValue
        let predicate = Predicate<Item> { item in
            // Type-check each standard predicate expression separately.
            typealias Expression = PredicateExpressions
            let sameMarket = Expression.Equal(
                lhs: Expression.KeyPath(root: item, keyPath: \Item.marketplaceKey),
                rhs: Expression.Value(market)
            )
            let isSold = Expression.Equal(
                lhs: Expression.KeyPath(root: item, keyPath: \Item.statusKey),
                rhs: Expression.Value(sold)
            )
            let sample = Expression.KeyPath(root: item, keyPath: \Item.isSample)
            let sampleFlagMissing = Expression.Equal(lhs: sample, rhs: Expression.Value<Bool?>(nil))
            let sampleFlagFalse = Expression.Equal(lhs: sample, rhs: Expression.Value<Bool?>(false))
            let isRealItem = Expression.Disjunction(lhs: sampleFlagMissing, rhs: sampleFlagFalse)
            let hasEnteredShipping = Expression.Equal(
                lhs: Expression.KeyPath(root: item, keyPath: \Item.shippingWasEntered),
                rhs: Expression.Value<Bool?>(true)
            )
            let soldInMarket = Expression.Conjunction(lhs: sameMarket, rhs: isSold)
            let realItemWithShipping = Expression.Conjunction(lhs: isRealItem, rhs: hasEnteredShipping)
            return Expression.Conjunction(lhs: soldInMarket, rhs: realItemWithShipping)
        }
        let sortBy = [
            SortDescriptor(\Item.soldAt, order: .reverse),
            SortDescriptor(\Item.createdAt, order: .reverse),
        ]
        var request = FetchDescriptor<Item>(predicate: predicate, sortBy: sortBy)
        request.fetchLimit = 1
        do {
            lastShipping = nil
            let matches: [Item] = try context.fetch(request)
            if let previous = matches.first, let amount = previous.shippingCost {
                let method = previous.shippingMethod ?? Item.shippingMethod(.none, for: amount)
                lastShipping = (market, method, amount)
            }
            shippingLookupFailed = false
        } catch {
            lastShipping = nil
            shippingLookupFailed = true
        }
    }

    private var sale: Sale? {
        guard let price = Ledger.yen(price, minimum: minimumPrice),
              let shippingCost,
              packing.isEmpty || Ledger.yen(packing) != nil,
              actualFee.isEmpty || Ledger.yen(actualFee) != nil,
              original == nil || feeRate.isEmpty || Ledger.rate(feeRate) != nil,
              let cost = purchase.isEmpty && item == nil ? 0 : Ledger.yen(purchase) else { return nil }
        let effectiveFrom = if let original {
            original.feeRate == appliedRate ? original.effectiveFrom : nil
        } else {
            rule?.effectiveFrom
        }
        return Sale(date: date, price: price, feeRate: appliedRate, method: displayedShippingMethod,
                    manualCost: shippingCost,
                    cost: cost,
                    packing: Ledger.yen(packing) ?? 0,
                    rounding: usesFeeEstimate ? .estimatedDown : rounding, effectiveFrom: effectiveFrom,
                    actualFee: Ledger.yen(actualFee), restoring: original != nil)
    }

    var body: some View {
        ScrollViewReader { scroll in
            form.onChange(of: editingShipping) { _, editing in
                if editing {
                    withAnimation { scroll.scrollTo("sale-shipping-method", anchor: .top) }
                }
            }
        }
    }

    private var form: some View {
        Form {
            Section {
                if let item, original == nil {
                    LabeledContent("商品名", value: item.name)
                } else {
                    TextField("商品名", text: $name)
                }
                YenField(title: "売価（円）", value: $price)
                YenField(title: "仕入れ値（円）", value: $purchase)
                if original != nil {
                    LabeledContent("販売先", value: defaults.marketplaceTitle(for: marketplaceKey))
                } else {
                    Picker("販売先", selection: $marketplaceKey) {
                        ForEach(Marketplace.allCases) { Text($0.title).tag($0.rawValue) }
                        if subscriptions.plan.allowsProFeatures {
                            ForEach(defaults.customMarketplaces ?? []) { Text($0.name).tag($0.id) }
                        }
                        if Marketplace(rawValue: marketplaceKey) == nil,
                           !subscriptions.plan.allowsProFeatures || customMarketplace == nil {
                            Text(defaults.marketplaceTitle(for: marketplaceKey)).tag(marketplaceKey)
                        }
                    }
                    .onChange(of: marketplaceKey) {
                        actualFee = ""
                        usesEstimatedFee = false
                    }
                }
            }
            Section {
                Menu {
                    ForEach(ShippingMethod.allCases) { option in
                        Button {
                            editingShipping = false
                            if keepsManualShipping(for: option) { return }
                            method = option
                            shippingOverride = nil
                            shippingWasEntered = false
                        } label: {
                            let label = shippingMenuLabel(for: option)
                            if option == displayedShippingMethod {
                                Label(label, systemImage: "checkmark")
                            } else {
                                Text(label)
                            }
                        }
                    }
                } label: {
                    LabeledContent {
                        Label(shippingTitle(displayedShippingMethod), systemImage: "chevron.up.chevron.down")
                            .foregroundStyle(.primary)
                    } label: {
                        Text("配送方法")
                    }
                }
                .accessibilityLabel("配送方法")
                .accessibilityValue(shippingTitle(displayedShippingMethod))
                .accessibilityIdentifier("sale-shipping-method")
                .id("sale-shipping-method")
                shippingField
            } footer: {
                if usesPresetShipping {
                    if method == .other && presetCost == 0 {
                        Text("送料が空欄の場合は0円で計算します。")
                    } else if let label = presetLabel(for: method) {
                        Text("送料の初期値は\(yenText(presetCost))（\(label)）です。")
                    }
                }
            }
            Section {
                if requiresActualFee {
                    YenField(title: "実際の手数料（円）", value: $actualFee)
                    if let estimatedFee, actualFee.isEmpty {
                        Toggle("参考値 \(yenText(estimatedFee))を使う", isOn: $usesEstimatedFee)
                        Text("手数料の概算です。取引画面で実際の金額を確認してください。")
                            .font(.footnote)
                    }
                    Text("\(feeConfirmation)。実際の金額は取引画面で確認できます。手数料が無料なら0円を入力してください。")
                        .font(.footnote)
                }
                YenField(title: "梱包費（任意・円）", value: $packing)
            }
            if original == nil, shipping.isEmpty, let recentShipping {
                Button("前回の送料 \(yenText(recentShipping.amount))を使う") {
                    method = recentShipping.method
                    shippingOverride = String(recentShipping.amount)
                    shippingWasEntered = true
                }
                .frame(minHeight: 44)
            }
            if shippingLookupFailed {
                Text("前回の送料を読み込めません。送料を直接入力してください。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            DisclosureGroup("売却日・手数料の設定") {
                DatePicker("売却日", selection: $date, in: ...Date.now, displayedComponents: .date)
                    .environment(\.timeZone, Ledger.calendar.timeZone)
                if original != nil {
                    NumberField(title: "この商品の手数料率（%）", value: $feeRate, keyboard: .decimalPad)
                }
                if !requiresActualFee {
                    YenField(title: "実際の手数料（任意）", value: $actualFee)
                }
            }
            if let sale {
                DisclosureGroup("利益の内訳") {
                    Text(feeDescription(sale)).font(.footnote)
                    LabeledContent("手数料", value: yenText(sale.fee))
                    let presetSuffix = usesPresetShipping
                        ? presetLabel(for: method).map { "（\($0)）" } ?? "" : ""
                    LabeledContent("送料", value: "\(yenText(sale.shipping))\(presetSuffix)")
                    LabeledContent("仕入れ値", value: yenText(sale.cost))
                    LabeledContent("梱包費", value: yenText(sale.packing))
                }
            }
            if let notice { Text(notice).foregroundStyle(.red) }
            if savedForNext {
                Text("売却を保存しました。").foregroundStyle(.secondary)
            }
            if item == nil {
                Button("保存して次の売却へ") { submit(continueEntry: true) }
                    .frame(minHeight: 44)
            }
            if original != nil {
                Button("取引取消・返品を記録", role: .destructive) { showingReversal = true }
                    .confirmationDialog("この売上を集計から外しますか？", isPresented: $showingReversal) {
                        Button("取引取消を記録", role: .destructive) { reverse(.cancelled) }
                        Button("返品を記録", role: .destructive) { reverse(.returned) }
                    }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let sale {
                ProfitAmount(title: "利益", amount: sale.profit)
                    .accessibilityIdentifier("sale-profit-preview")
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if editingShipping {
                Button("キーボードを閉じる") { editingShipping = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(.regularMaterial)
            }
        }
        .navigationTitle(original != nil ? "売却内容を修正" : "売却を記録")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: marketplaceKey) { loadRecentShipping() }
        .toolbar {
            if item == nil || item?.modelContext != nil {
                ToolbarItem(placement: .cancellationAction) { Button("閉じる", action: onDone) }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(original == nil ? "完了" : "保存") { submit() }
            }
        }
    }

    private func keepsManualShipping(for option: ShippingMethod) -> Bool {
        option == .other && option == displayedShippingMethod && !usesPresetShipping
    }

    private func shippingMenuLabel(for option: ShippingMethod) -> String {
        let title = shippingTitle(option)
        guard !keepsManualShipping(for: option), let label = presetLabel(for: option) else { return title }
        let suffix = label == "目安" ? "（目安）" : ""
        return "\(title)・\(yenText(presetCost(for: option)))\(suffix)"
    }

    private func feeDescription(_ sale: Sale) -> String {
        if sale.actualFee != nil {
            return sale.feeRate == nil ? "手数料率は要確認・取引画面の手数料を使用" : "取引画面の手数料を使用"
        }
        guard let rate = sale.feeRate else { return "手数料率は要確認" }
        let description = if sale.rounding == .unconfirmed {
            "端数なし"
        } else {
            sale.rounding.title
        }
        let label = "売価の\(Ledger.rateText(rate))%・\(description)"
        guard let day = sale.effectiveFrom, day > 0 else { return label }
        return "\(label)（\(day / 10_000)年\(day / 100 % 100)月\(day % 100)日から）"
    }

    private func reverse(_ status: ItemStatus) {
        guard let item else { return }
        item.statusKey = status.rawValue
        if saveLedger(context) { onDone() } else { notice = saveError }
    }

    private func submit(continueEntry: Bool = false) {
        savedForNext = false
        let enteredName = Ledger.itemName(name)
        if item == nil, enteredName == nil {
            notice = "商品名を入力してください。"
            return
        }
        guard Marketplace(rawValue: marketplaceKey) != nil || item?.marketplaceKey == marketplaceKey ||
                (subscriptions.plan.allowsProFeatures && customMarketplace != nil) else {
            notice = "販売先を選び直してください。"
            return
        }
        guard let salePrice = Ledger.yen(price, minimum: minimumPrice) else {
            notice = "売価を\(minimumPrice)円以上で入力してください。"
            return
        }
        if requiresActualFee && actualFee.isEmpty && !usesFeeEstimate {
            notice = "取引画面の手数料を入力してください。無料の場合は0円を入力してください。"
            return
        }
        if !actualFee.isEmpty && (Ledger.yen(actualFee).map { $0 <= salePrice } != true) {
            notice = "手数料を0円から売価までの整数で入力してください。"
            return
        }
        guard let sale else {
            notice = "送料・梱包費・仕入れ値・手数料率の入力を確認してください。"
            return
        }
        let target = existingItem ?? item.flatMap { $0.modelContext == nil ? nil : $0 }
            ?? Item(name: item?.name ?? enteredName ?? "商品名なし", purchaseCost: sale.cost,
                    listingPrice: item?.listingPrice ?? sale.price, marketplaceKey: marketplaceKey, status: .sold)
        if let item, target !== item {
            target.name = item.name
            target.listingPrice = item.listingPrice
            target.photoData = item.photoData
        }
        if original != nil, let enteredName { target.name = enteredName }
        target.purchaseCost = sale.cost
        target.marketplaceKey = marketplaceKey
        let recordedMethod = displayedShippingMethod
        target.record(sale, method: recordedMethod)
        target.shippingWasEntered = shippingWasEntered
        if target.modelContext == nil { context.insert(target) }
        guard saveLedger(context) else {
            notice = saveError
            return
        }
        if continueEntry {
            name = ""
            price = ""
            if method != recordedMethod && (shippingOverride ?? "").isEmpty {
                shippingOverride = String(sale.shipping)
            }
            method = recordedMethod
            actualFee = ""
            usesEstimatedFee = false
            purchase = ""
            date = .now
            packing = ""
            notice = nil
            savedForNext = true
            loadRecentShipping()
        } else {
            onDone()
        }
    }
}

@MainActor
struct DefaultsEditor: View {
    @Environment(SubscriptionStore.self) private var subscriptions
    @AppStorage(Defaults.storageKey) private var defaultsData = Data()
    @State private var rates: [String: String] = [:]
    @State private var effectiveDate = Date.now
    @State private var costs: [String: String] = [:]
    @State private var notice: String?
    @State private var showingPaywall = false
    let onDone: () -> Void

    var body: some View {
        let defaults = Defaults(data: defaultsData)
        Form {
            Section {
                ForEach(Marketplace.allCases) { market in
                    let key = market.rawValue
                    let rule = defaults.feeRule(for: key, on: effectiveDate)
                    let startingRate = rule?.rate.map(Ledger.rateText) ?? ""
                    NumberField(title: "\(market.title)（\(rule?.rateLabel ?? "要確認")）",
                                value: field($rates, key, startingRate), keyboard: .decimalPad)
                }
                DatePicker("適用開始日", selection: $effectiveDate, displayedComponents: .date)
                    .environment(\.timeZone, Ledger.calendar.timeZone)
            } header: {
                Text("手数料率の初期値（%）")
            } footer: {
                Text("取引画面で料率をご確認ください。保存済みの売上には反映されません。")
            }
            Section("送料の初期値（円）") {
                ForEach(ShippingMethod.allCases) { method in
                    YenField(title: "\(method.title)（\(defaults.costLabel(for: method))）",
                             value: field($costs, method.rawValue, String(defaults.cost(for: method))))
                }
            }
            Section("カスタム販売先") {
                if subscriptions.plan.allowsProFeatures {
                    ForEach(defaults.customMarketplaces ?? []) { marketplace in
                        NavigationLink(marketplace.name) { CustomMarketplaceEditor(marketplace: marketplace) }
                    }
                    NavigationLink("販売先を追加") { CustomMarketplaceEditor() }
                } else {
                    Button("プロプランで販売先を追加") { showingPaywall = true }
                }
            }
            if let notice { Text(notice).foregroundStyle(.red) }
            Section {
                LegalLinks()
            }
        }
        .navigationTitle("初期値の設定")
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("閉じる", action: onDone) }
            ToolbarItem(placement: .confirmationAction) { Button("保存", action: submit) }
        }
    }

    private func field(_ values: Binding<[String: String]>, _ key: String, _ fallback: String) -> Binding<String> {
        Binding(get: { values.wrappedValue[key] ?? fallback },
                set: { values.wrappedValue[key] = $0 })
    }

    private func submit() {
        var defaults = Defaults(data: defaultsData)
        for (key, input) in rates {
            guard let rate = Ledger.rate(input) else {
                notice = "手数料率は0〜100%で、小数第2位まで入力できます。"
                return
            }
            defaults.setRate(rate, for: key, effectiveOn: effectiveDate)
        }
        for (key, input) in costs {
            guard let cost = Ledger.yen(input) else {
                notice = "送料は0円以上の整数で入力してください。"
                return
            }
            defaults.costs[key] = cost
        }
        guard let data = try? JSONEncoder().encode(defaults) else {
            notice = saveError
            return
        }
        defaultsData = data
        onDone()
    }
}

struct YenField: View {
    let title: String
    @Binding var value: String

    var body: some View {
        NumberField(title: title, value: $value, keyboard: .numberPad)
    }
}

struct NumberField: View {
    let title: String
    @Binding var value: String
    let keyboard: UIKeyboardType

    var body: some View {
        LabeledContent {
            TextField("0", text: $value)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .accessibilityLabel(title)
        } label: {
            Text(title)
        }
    }
}
