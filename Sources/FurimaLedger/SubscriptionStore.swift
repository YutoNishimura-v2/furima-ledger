import Foundation
import LedgerDomain
import Observation
import StoreKit

enum SubscriptionOffer: String, CaseIterable, Identifiable {
    case monthly = "app.furimaledger.pro.monthly"
    case yearly = "app.furimaledger.pro.yearly"

    var id: String { rawValue }
    var title: String { self == .yearly ? "年額プラン" : "月額プラン" }
    var interval: String { self == .yearly ? "年" : "月" }
}

@MainActor
@Observable
final class SubscriptionStore {
    private(set) var hasEntitlement = ScreenshotDemo.unlocksPro
    private(set) var hasCheckedEntitlement = false
    private(set) var entitlementExpiration: Date?
    var plan: Plan { Plan(hasEntitlement: hasEntitlement) }

    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private var refreshGeneration = 0

    deinit {
        updates?.cancel()
    }

    func startListening() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                guard case .verified(let transaction) = result,
                      SubscriptionOffer(rawValue: transaction.productID) != nil else { continue }
                await self.refreshEntitlement()
                await transaction.finish()
            }
        }
    }

    func refreshEntitlement() async {
        refreshGeneration += 1
        let generation = refreshGeneration
        var entitled = false
        var expiration: Date?
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               SubscriptionOffer(rawValue: transaction.productID) != nil,
               transaction.revocationDate == nil, !transaction.isUpgraded {
                entitled = true
                var validUntil = transaction.expirationDate
                if let validUntilDate = validUntil, validUntilDate <= .now,
                   let status = await transaction.subscriptionStatus, status.state == .inGracePeriod,
                   case .verified(let renewal) = status.renewalInfo,
                   let graceEnd = renewal.gracePeriodExpirationDate {
                    validUntil = graceEnd
                }
                if let validUntil, expiration.map({ validUntil > $0 }) ?? true {
                    expiration = validUntil
                }
            }
        }
        guard !Task.isCancelled, generation == refreshGeneration else { return }
        hasEntitlement = entitled
        entitlementExpiration = expiration
        hasCheckedEntitlement = true
    }

    func purchase(_ product: Product) async throws -> PurchaseOutcome {
        switch try await product.purchase() {
        case .success(let result):
            let transaction = try result.payloadValue
            await refreshEntitlement()
            await transaction.finish()
            return .purchased
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            throw PurchaseError.unknownResult
        }
    }

    func restore() async throws {
        try await AppStore.sync()
        await refreshEntitlement()
    }

    enum PurchaseOutcome {
        case purchased, pending, cancelled
    }

    private enum PurchaseError: Error {
        case unknownResult
    }
}
