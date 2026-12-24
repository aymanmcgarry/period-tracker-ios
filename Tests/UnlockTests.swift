import StoreKitTest
import XCTest
@testable import Cyclamen

@MainActor
final class UnlockTests: XCTestCase {
    private var shop: SKTestSession!

    private func newPhone() async throws -> (AppModel, Unlock) {
        shop = try SKTestSession(configurationFileNamed: "Cyclamen")
        shop.disableDialogs = true
        shop.clearTransactions()
        try Store.save(Saved())
        let model = AppModel(), unlock = Unlock(model)
        await unlock.fetchPrice()
        return (model, unlock)
    }

    override func tearDown() async throws { shop?.clearTransactions() }

    func testPayingUnlocksAndSticks() async throws {
        let (_, unlock) = try await newPhone()
        XCTAssertEqual(unlock.status, .ready(price: "$14.99"))
        await unlock.pay()
        XCTAssertNil(unlock.notice)
        XCTAssertTrue(try Store.load().paid)
    }

    func testARefundLocksAgain() async throws {
        let (model, unlock) = try await newPhone()
        await unlock.pay()
        let payment = try XCTUnwrap(shop.allTransactions().last)
        try shop.refundTransaction(identifier: payment.identifier)
        let deadline = Date.now + 10
        while model.paid, .now < deadline {
            try await Task.sleep(for: .seconds(0.4))
            await unlock.readReceipt()
        }
        XCTAssertFalse(model.paid)
    }

    func testNoRecordFromAppleChangesNothing() async throws {
        let (model, unlock) = try await newPhone()
        model.change { $0.paid = true }
        await unlock.readReceipt()
        XCTAssertTrue(model.paid)
    }
}
