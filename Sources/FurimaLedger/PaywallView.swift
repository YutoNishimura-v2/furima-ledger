import LedgerDomain
import StoreKit
import SwiftUI

@MainActor
struct PaywallView: View {
    @Environment(SubscriptionStore.self) private var subscriptions
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selected = SubscriptionOffer.yearly
    @State private var products: [String: Product] = [:]
    @State private var hasYearlyTrial = false
    @State private var loading = true
    @State private var loadingAttempt = 0
    @State private var busy = false
    @State private var notice: String?

    var fromItemLimit = false
    var fromAnnualReport = false
    private var isDemo: Bool { ScreenshotDemo.showsPaywall }
    private let demoNotice = "撮影用のため、購入・復元はできません。"

    var body: some View {
        NavigationStack {
            Form {
                if subscriptions.hasEntitlement {
                    Text("プロプランに登録済み")
                } else {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(fromAnnualReport ? "過去の年の集計・CSV書き出し" : "商品を上限なく登録")
                                .font(.title2.weight(.semibold))
                            Text("在庫登録の上限なし、年次CSV、利益ウィジェット")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if fromItemLimit {
                                Text("無料プランの上限（\(Plan.freeActiveItemLimit)件）に達しました。")
                                    .font(.subheadline)
                            }
                            planComparison
                        }
                        .listRowSeparator(.hidden)
                    }
                    Section("プランを選ぶ") {
                        ForEach(SubscriptionOffer.allCases.reversed()) { offer in
                            offerRow(offer)
                        }
                        if let yearlySavingsText {
                            DisclosureGroup("年額プランの内訳") {
                                Text(yearlySavingsText).font(.subheadline)
                            }
                        }
                        if loading {
                            ProgressView("料金を取得中")
                        } else if !isDemo && products.count != SubscriptionOffer.allCases.count {
                            Button("料金を再取得") { loadingAttempt += 1 }
                                .disabled(busy)
                        }
                    }
                    Section {
                        if selected == .yearly && hasYearlyTrial {
                            Text("無料期間中も設定から解約できます。")
                                .font(.subheadline)
                                .listRowSeparator(.hidden)
                        }
                        Button {
                            guard let product = products[selected.id] else { return }
                            perform { try await purchase(product) }
                        } label: {
                            Text(purchaseTitle)
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isDemo || loading || busy || products[selected.id] == nil)
                        .accessibilityIdentifier("paywall-purchase")
                        .listRowSeparator(.hidden)
                        if isDemo {
                            Text(demoNotice)
                                .font(.subheadline)
                                .listRowSeparator(.hidden)
                        }
                        Text(renewalTerms)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("paywall-renewal-terms")
                    }
                }
                Section {
                    Button("購入を復元") { perform { try await restore() } }
                        .disabled(isDemo || busy)
                    if busy { ProgressView("確認中") }
                    if let notice { Text(notice).foregroundStyle(.secondary) }
                    LegalLinks()
                }
            }
            .navigationTitle("フリマ台帳 プロ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }.disabled(busy)
                }
            }
        }
        .interactiveDismissDisabled(busy)
        .task(id: loadingAttempt) { await loadProducts() }
    }

    private var planComparison: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
            GridRow {
                if !stacksFeatures { Text("機能") }
                Text("無料").accessibilityIdentifier("paywall-free-heading")
                Text("プロ").accessibilityIdentifier("paywall-pro-heading")
            }
            .fontWeight(.semibold)
            Divider()
            comparisonRow("取引完了前の商品", free: "\(Plan.freeActiveItemLimit)件まで", pro: "無制限")
            comparisonRow("年間集計", free: "当年", pro: "すべての年")
            comparisonRow("年次CSV")
            comparisonRow("利益ウィジェット")
            comparisonRow("カスタム販売先")
        }
        .font(.footnote)
        .padding(.top, 4)
    }

    /// At accessibility sizes the feature name takes its own line so the two plan columns stay readable.
    private var stacksFeatures: Bool { dynamicTypeSize.isAccessibilitySize }

    @ViewBuilder
    private func comparisonRow(_ feature: String, free: String = "対象外", pro: String = "利用可") -> some View {
        if stacksFeatures {
            Text(feature)
                .fontWeight(.semibold)
                .accessibilityHidden(true)
        }
        GridRow {
            if !stacksFeatures { Text(feature) }
            Text(free)
                .accessibilityLabel(Text("\(feature)、無料 \(free)"))
            Text(pro)
                .fontWeight(.medium)
                .accessibilityLabel(Text("\(feature)、プロ \(pro)"))
        }
    }

    private func offerRow(_ offer: SubscriptionOffer) -> some View {
        Button {
            selected = offer
        } label: {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(offer.title).font(.headline)
                    if offer == .yearly {
                        Text("おすすめ")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                    if let price = displayPrice(for: offer) {
                        Text("\(price) / \(offer.interval)")
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    } else if !loading {
                        Text("料金を取得できませんでした").foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: selected == offer ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .padding(12)
            .background(Color.accentColor.opacity(selected == offer ? 0.10 : 0), in: RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(selected == offer ? Color.accentColor : Color.secondary.opacity(0.25))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowSeparator(.hidden)
        .foregroundStyle(.primary)
        .accessibilityIdentifier(offer == .yearly ? "paywall-yearly" : "paywall-monthly")
        .accessibilityAddTraits(selected == offer ? .isSelected : [])
        .disabled(busy)
    }

    private var yearlySavingsText: String? {
        let yearlyProduct = products[SubscriptionOffer.yearly.id]
        let yearlyPrice = yearlyProduct?.price ?? demoPrice(for: .yearly)
        guard let yearlyPrice else { return nil }
        let equivalent = yearlyPrice / 12
        let formatted = if let yearlyProduct {
            equivalent.formatted(yearlyProduct.priceFormatStyle)
        } else {
            equivalent.formatted(.currency(code: "JPY").locale(Locale(identifier: "ja_JP")))
        }
        let monthlyPrice = products[SubscriptionOffer.monthly.id]?.price ?? demoPrice(for: .monthly)
        let equivalentText = "月あたり約\(formatted)"
        guard let monthlyPrice else { return equivalentText }
        let twelveMonthlyPayments = monthlyPrice * 12
        guard yearlyPrice < twelveMonthlyPayments else { return equivalentText }

        let savings = (twelveMonthlyPayments - yearlyPrice) / twelveMonthlyPayments
        let discount = savings.formatted(.percent.precision(.fractionLength(0)).locale(Locale(identifier: "ja_JP")))
        return "\(equivalentText)・月額プラン12か月分より約\(discount)お得"
    }

    private func demoPrice(for offer: SubscriptionOffer) -> Decimal? {
        guard isDemo, let value = ProcessInfo.processInfo.environment[offer.id].flatMap(Int.init) else { return nil }
        return Decimal(value)
    }

    private func displayPrice(for offer: SubscriptionOffer) -> String? {
        if isDemo {
            let value = ProcessInfo.processInfo.environment[offer.id].flatMap(Int.init)
            return value.map(yenText)
        }
        return products[offer.id]?.displayPrice
    }

    private var purchaseTitle: String {
        if selected == .yearly && hasYearlyTrial { return "14日間の無料体験を始める" }
        return "\(selected.title)に登録"
    }

    private var renewalTerms: String {
        let cancellation = "更新を止めるには、期間終了の24時間前までに設定の「サブスクリプション」で解約してください。"
        guard let price = displayPrice(for: selected) else {
            return "サブスクリプションは自動更新されます。" + cancellation
        }
        let pricePerInterval = "\(price) / \(selected.interval)"
        if selected == .yearly && hasYearlyTrial {
            return "無料期間が終わると\(pricePerInterval)で自動更新され、Apple Accountに請求されます。" + cancellation
        }
        return "購入確定時に\(price)がApple Accountに請求され、\(pricePerInterval)で自動更新されます。" + cancellation
    }

    private func loadProducts() async {
        if isDemo {
            hasYearlyTrial = ProcessInfo.processInfo.environment["FURIMA_DEMO_YEARLY_TRIAL"] == "1"
            loading = false
            return
        }
        loading = true
        defer { loading = false }
        do {
            let offers = try await Product.products(for: SubscriptionOffer.allCases.map(\.id))
            if let subscription = offers.first(where: { $0.id == SubscriptionOffer.yearly.id })?.subscription,
               let trial = subscription.introductoryOffer, trial.paymentMode == .freeTrial,
               (trial.period.unit == .week && trial.period.value == 2
                || trial.period.unit == .day && trial.period.value == 14) {
                hasYearlyTrial = await subscription.isEligibleForIntroOffer
            } else {
                hasYearlyTrial = false
            }
            products = Dictionary(uniqueKeysWithValues: offers.map { ($0.id, $0) })
        } catch {
            // Previous prices, if available, remain usable. Missing prices offer a retry in the form.
        }
    }

    private func perform(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        notice = nil
        Task {
            defer { busy = false }
            do {
                try await action()
            } catch {
                notice = "購入情報を確認できませんでした。もう一度お試しください。"
            }
        }
    }

    private func purchase(_ product: Product) async throws {
        switch try await subscriptions.purchase(product) {
        case .purchased:
            if subscriptions.hasEntitlement {
                dismiss()
            } else {
                notice = "購入情報を反映できませんでした。「購入を復元」をお試しください。"
            }
        case .pending:
            notice = "購入の承認を待っています。承認後に自動で反映されます。"
        case .cancelled:
            break
        }
    }

    private func restore() async throws {
        try await subscriptions.restore()
        if subscriptions.hasEntitlement {
            dismiss()
        } else {
            notice = "復元できる有効な購入がありません。"
        }
    }
}
