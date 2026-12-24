import StoreKitTest
import XCTest
@testable import Cyclamen

@MainActor
final class UnlockTests: XCTestCase {
    private var shop: SKTestSession!

    /// Waits for Apple's answer to arrive by itself, the way it does after a parent approves.
    private func wait(_ seconds: TimeInterval = 10, until done: () -> Bool) async throws {
        let deadline = Date.now + seconds
        while !done(), .now < deadline { try await Task.sleep(for: .seconds(0.3)) }
    }

    private func newPhone() async throws -> (AppModel, Unlock) {
        // Seen on 26.3 to 26.5 and on 27.2: the simulator's App Store never answers.
        if #available(iOS 26.3, *) { throw XCTSkip("Test purchases only work on iOS 26.2 and older") }
        shop = try SKTestSession(configurationFileNamed: "Cyclamen")
        shop.resetToDefaultState()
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
        XCTAssertNil(model.save(Period(start: model.today - 12, end: model.today - 8)))
        await unlock.pay()
        let payment = try XCTUnwrap(shop.allTransactions().last)
        try shop.refundTransaction(identifier: payment.identifier)
        let deadline = Date.now + 10
        while model.paid, .now < deadline {
            try await Task.sleep(for: .seconds(0.4))
            await unlock.readReceipt()
        }
        XCTAssertFalse(model.paid)
        XCTAssertEqual(model.journal.periods.count, 1, "the person's dates stay")
    }

    func testNoRecordFromAppleChangesNothing() async throws {
        let (model, unlock) = try await newPhone()
        model.change { $0.paid = true }
        await unlock.readReceipt()
        XCTAssertTrue(model.paid)
    }

    func testTappingPayTwiceBuysOnce() async throws {
        let (model, unlock) = try await newPhone()
        async let first: Void = unlock.pay()
        async let second: Void = unlock.pay()
        _ = await (first, second)
        XCTAssertTrue(model.paid)
        XCTAssertEqual(shop.allTransactions().count, 1)
    }

    func testAParentApprovesLater() async throws {
        let (model, unlock) = try await newPhone()
        unlock.start()
        shop.askToBuyEnabled = true
        await unlock.pay()
        XCTAssertFalse(model.paid)
        XCTAssertEqual(unlock.notice, "Waiting for approval. It unlocks by itself once approved.")
        XCTAssertEqual(unlock.status, .ready(price: "$14.99"))
        try shop.approveAskToBuyTransaction(identifier: XCTUnwrap(shop.allTransactions().last).identifier)
        try await wait { model.paid }
        XCTAssertTrue(model.paid)
    }

    func testAParentSaysNo() async throws {
        let (model, unlock) = try await newPhone()
        unlock.start()
        shop.askToBuyEnabled = true
        await unlock.pay()
        try shop.declineAskToBuyTransaction(identifier: XCTUnwrap(shop.allTransactions().last).identifier)
        try await wait(3) { model.paid }
        XCTAssertFalse(model.paid)
        XCTAssertEqual(unlock.status, .ready(price: "$14.99"), "they can try again")
    }

    func testAnInterruptedPaymentFinishesOnce() async throws {
        let (model, unlock) = try await newPhone()
        unlock.start()
        shop.interruptedPurchasesEnabled = true
        await unlock.pay()
        XCTAssertFalse(model.paid)
        shop.interruptedPurchasesEnabled = false
        try shop.resolveIssueForTransaction(identifier: XCTUnwrap(shop.allTransactions().last).identifier)
        try await wait { model.paid }
        XCTAssertTrue(model.paid)
        XCTAssertEqual(shop.allTransactions().filter { $0.state == .purchased }.count, 1)
    }

    func testCancellingSaysNothing() async throws {
        let (model, unlock) = try await newPhone()
        try await shop.setSimulatedError(.generic(.userCancelled), forAPI: .purchase)
        await unlock.pay()
        XCTAssertFalse(model.paid)
        XCTAssertNil(unlock.notice)
        XCTAssertEqual(unlock.status, .ready(price: "$14.99"))
    }

    func testAFailedPaymentUnlocksNothing() async throws {
        let (model, unlock) = try await newPhone()
        try await shop.setSimulatedError(.generic(.networkError(URLError(.networkConnectionLost))), forAPI: .purchase)
        await unlock.pay()
        XCTAssertFalse(model.paid)
        XCTAssertEqual(unlock.notice, "The payment did not go through, so nothing was unlocked. Please try again.")
        try await shop.setSimulatedError(nil, forAPI: .purchase)
        await unlock.pay()
        XCTAssertTrue(model.paid)
    }

    func testTheStoreCantBeReached() async throws {
        _ = try await newPhone()
        try await shop.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .loadProducts)
        let model = AppModel(), unlock = Unlock(model)
        model.change { $0.paid = true }
        await unlock.fetchPrice()
        XCTAssertEqual(unlock.status, .unreachable)
        XCTAssertTrue(model.paid, "someone who paid stays unlocked")
        try await shop.setSimulatedError(nil, forAPI: .loadProducts)
        await unlock.fetchPrice()
        XCTAssertEqual(unlock.status, .ready(price: "$14.99"))
    }

    func testRestoring() async throws {
        let (model, unlock) = try await newPhone()
        await unlock.restore()
        XCTAssertEqual(unlock.notice, "This Apple Account has no earlier payment for this app.")
        await unlock.pay()
        // A fresh install knows nothing about the payment.
        try Store.save(Saved())
        model.load()
        XCTAssertFalse(model.paid)
        await unlock.restore()
        XCTAssertTrue(model.paid)
        XCTAssertEqual(unlock.notice, "Restored. Everything is unlocked.")
    }
}
