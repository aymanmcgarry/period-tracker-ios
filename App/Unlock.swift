import Observation
import StoreKit

/// The one monthly plan. `AppModel.paid` is the only place that says whether it is on.
@MainActor @Observable
final class Unlock {
    enum Status: Equatable { case loading, unreachable, ready(price: String), working }

    static let productID = "app.cyclamen.ios.plus.monthly"
    private(set) var status = Status.loading
    var notice: String?

    @ObservationIgnored private var item: Product?
    @ObservationIgnored private var listeners: [Task<Void, Never>] = []
    private let model: AppModel

    init(_ model: AppModel) { self.model = model }

    /// Asks Apple about everything once, and then listens. Tests turn the listening off, because news that arrives at the same moment hides a question that was never asked.
    func start(listens: Bool = true) {
        guard listeners.isEmpty else { return }
        #if DEBUG
        if Demo.hearsNoNews { Task { await noteStore(); await fetchPrice() }; return }
        #endif
        if listens { listeners = [
            // Renewals, approvals by a parent, refunds and purchases made on another device.
            Task { [weak self] in for await result in Transaction.updates { await self?.receive(result) } },
            // Cancelling, a card that failed, and the end of the plan.
            Task { [weak self] in for await _ in Product.SubscriptionInfo.Status.updates { await self?.check() } },
            Task { [weak self] in for await _ in Storefront.updates { await self?.noteStore() } },
        ] }
        Task { await noteStore(); await check(); await fetchPrice() }
    }

    private func noteStore() async {
        #if DEBUG
        if let country = Demo.store { return model.noteStore(country) }
        #endif
        model.noteStore(await Storefront.current?.countryCode)
    }

    func fetchPrice() async {
        #if DEBUG
        if let price = Demo.price { status = .ready(price: price); return }
        #endif
        if item == nil {
            status = .loading
            item = try? await Product.products(for: [Self.productID]).first
        }
        status = item.map { .ready(price: $0.displayPrice) } ?? .unreachable
    }

    func pay() async {
        guard case .ready = status, let item else { return }
        await whileWorking {
            do {
                let last = try? await Transaction.latest(for: Self.productID)?.payloadValue
                var outcome = try await item.purchase()
                // iOS 27 can answer with the month that already ended, and sells nothing. Putting that one away and asking again does sell.
                // Only for a payment that was there before, so a wrong clock can never lead to paying twice.
                if case .success(let result) = outcome, let old = try? result.payloadValue, old.id == last?.id, let ended = old.expirationDate, ended <= .now {
                    await old.finish()
                    outcome = try await item.purchase()
                }
                if case .success(let result) = outcome {
                    await self.receive(result)
                    if !self.model.paid { self.notice = say("Apple has not confirmed this payment yet. Try Restore in a minute.") }
                } else if case .pending = outcome {
                    self.notice = say("Waiting for approval. It starts by itself once approved.")
                }
            } catch StoreKitError.userCancelled {
                return
            } catch {
                self.notice = say("The payment did not go through, so nothing was started. Please try again.")
            }
        }
    }

    func restore() async {
        guard status != .working else { return }
        await whileWorking {
            do { try await AppStore.sync() } catch {
                if case StoreKitError.userCancelled = error { return }
                self.notice = say("The App Store can’t be reached right now.")
                return
            }
            await self.check()
            self.notice = self.model.paid ? say("Restored. Cyclamen Plus is on.") : say("This Apple Account has no active plan for this app.")
        }
    }

    /// Asks what Apple knows now. Without a record from Apple nothing changes, so being offline never locks anyone out.
    func check() async {
        if let latest = await Transaction.latest(for: Self.productID), let payment = try? latest.payloadValue { await apply(payment) }
    }

    private func receive(_ result: VerificationResult<Transaction>) async {
        // Apple's signature has to check out.
        guard let payment = try? result.payloadValue else { return }
        await payment.finish()
        guard payment.productID == Self.productID else { return }
        // Old months can arrive late, so the newest one decides.
        let latest = try? await Transaction.latest(for: Self.productID)?.payloadValue
        let isOld = latest.map { $0.id != payment.id && $0.purchaseDate > payment.purchaseDate } ?? false
        await apply(isOld ? latest! : payment)
    }

    private func apply(_ payment: Transaction) async {
        let current = await payment.subscriptionStatus
        let renewal = try? current?.renewalInfo.payloadValue
        let status: Plan.Status = switch current?.state {
        case .subscribed?: .active
        case .inGracePeriod?: .grace
        case .inBillingRetryPeriod?: .retrying
        case .expired?, .revoked?: .expired
        // iOS 27 still hands over the purchase after a parent said no, with a date in the future. Only this 0, which is no real state, tells.
        case let state? where state.rawValue == 0: .refused
        default: .unknown
        }
        let plan = Plan.read(expires: payment.expirationDate ?? payment.purchaseDate, refunded: payment.revocationDate != nil, status: status,
                             graceEnds: renewal?.gracePeriodExpirationDate, renews: renewal?.willAutoRenew ?? true, now: .now)
        // A plan that ends changes nothing else: every date and every free thing stays.
        model.change { $0.plan = plan }
    }

    private func whileWorking(_ step: () async -> Void) async {
        let before = status
        status = .working
        await step()
        status = before
    }
}
