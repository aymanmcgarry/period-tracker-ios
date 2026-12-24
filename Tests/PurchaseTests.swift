import StoreKitTest
import XCTest
@testable import Cyclamen

@MainActor
final class PurchaseTests: XCTestCase {
    private var session: SKTestSession!
    private var model: AppModel!
    private var purchases: Purchases!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Shop")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        try Store.save(Saved())
        model = AppModel()
        purchases = Purchases(model: model)
    }

    override func tearDown() async throws { session.clearTransactions() }

    func testPriceBuyingAndRefund() async throws {
        await purchases.load()
        XCTAssertEqual(purchases.product?.displayPrice, "$14.99")
        await purchases.buy()
        XCTAssertTrue(try Store.load().paid)

        let transaction = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: transaction.identifier)
        for _ in 0..<20 where model.paid {
            await purchases.refresh()
            try? await Task.sleep(for: .milliseconds(500))
        }
        XCTAssertFalse(try Store.load().paid)
    }

    func testItStaysOnWhenAppleSaysNothing() async {
        model.change { $0.paid = true }
        await purchases.refresh()
        XCTAssertTrue(model.paid)
    }
}
