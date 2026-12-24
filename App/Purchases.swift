import Observation
import StoreKit

/// One payment, for good. Apple handles the money, the app only asks if it was paid.
@MainActor @Observable
final class Purchases {
    static let id = "app.cyclamen.ios.lookahead"

    private(set) var product: Product?
    private(set) var couldNotLoad = false
    private(set) var busy = false
    var message: String?

    private let model: AppModel
    init(model: AppModel) { self.model = model }

    /// Runs for as long as the app is open.
    func watch() async {
        await refresh()
        await load()
        for await update in Transaction.updates {
            if case .verified(let transaction) = update { await transaction.finish() }
            await refresh()
        }
    }

    func load() async {
        guard product == nil else { return }
        couldNotLoad = false
        product = try? await Product.products(for: [Self.id]).first
        couldNotLoad = product == nil
    }

    func buy() async {
        guard let product, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                model.change { $0.paid = true }
            case .success(.unverified):
                message = "Apple could not confirm this purchase. Try Restore in a minute."
            case .pending:
                message = "This purchase is waiting for approval. It turns on by itself once approved."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = "The purchase did not go through. Please try again."
        }
    }

    func restore() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await AppStore.sync()
            await refresh()
            message = model.paid ? "Everything is unlocked." : "No earlier purchase was found for this Apple Account."
        } catch StoreKitError.userCancelled {
        } catch {
            message = "Could not reach the App Store. Please try again."
        }
    }

    /// Turns off only when Apple's own record says the money was refunded, never because the phone is offline.
    func refresh() async {
        guard case .verified(let transaction)? = await Transaction.latest(for: Self.id) else { return }
        model.change { $0.paid = transaction.revocationDate == nil }
    }
}
