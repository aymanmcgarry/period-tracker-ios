import Observation
import StoreKit

/// The single $14.99 payment. `AppModel.paid` is the only place that says whether it happened.
@MainActor @Observable
final class Unlock {
    enum Status: Equatable { case loading, unreachable, ready(price: String), working }

    static let productID = "app.cyclamen.ios.lookahead"
    private(set) var status = Status.loading
    var notice: String?

    @ObservationIgnored private var item: Product?
    @ObservationIgnored private var listener: Task<Void, Never>?
    private unowned let model: AppModel

    init(_ model: AppModel) { self.model = model }

    func start() {
        guard listener == nil else { return }
        // Catches approvals by a parent, refunds and purchases made on another device.
        listener = Task { [weak self] in
            for await result in Transaction.updates { await self?.apply(result) }
        }
        Task { await readReceipt(); await fetchPrice() }
    }

    func fetchPrice() async {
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
                let outcome = try await item.purchase()
                if case .success(let result) = outcome, await !self.apply(result) {
                    self.notice = "Apple has not confirmed this payment yet. Try Restore in a minute."
                } else if case .pending = outcome {
                    self.notice = "Waiting for approval. It unlocks by itself once approved."
                }
            } catch StoreKitError.userCancelled {
                return
            } catch {
                self.notice = "The payment did not go through, so nothing was unlocked. Please try again."
            }
        }
    }

    func restore() async {
        guard status != .working else { return }
        await whileWorking {
            do { try await AppStore.sync() } catch {
                if case StoreKitError.userCancelled = error { return }
                self.notice = "The App Store can’t be reached right now."
                return
            }
            await self.readReceipt()
            self.notice = self.model.paid ? "Restored. Everything is unlocked." : "This Apple Account has no earlier payment for this app."
        }
    }

    /// Without a record from Apple nothing changes, so being offline never locks anyone out.
    func readReceipt() async {
        if let latest = await Transaction.latest(for: Self.productID) { await apply(latest) }
    }

    /// False when Apple's signature doesn't check out.
    @discardableResult
    private func apply(_ result: VerificationResult<Transaction>) async -> Bool {
        guard let payment = try? result.payloadValue else { return false }
        if payment.productID == Self.productID {
            let refunded = payment.revocationDate != nil
            model.change { $0.paid = !refunded }
        }
        await payment.finish()
        return true
    }

    private func whileWorking(_ step: () async -> Void) async {
        let before = status
        status = .working
        await step()
        status = before
    }
}
