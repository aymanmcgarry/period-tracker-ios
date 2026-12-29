import StoreKitTest
import XCTest
@testable import Cyclamen

@MainActor
final class UnlockTests: XCTestCase {
    private let on = Plan(until: .now + 20 * 86_400)
    private var shop: SKTestSession!

    /// Waits for Apple's answer to arrive by itself, the way it does after a parent approves. On iOS 18 the simulator can take over 10 seconds.
    private func wait(_ seconds: TimeInterval = 45, until done: () -> Bool) async throws {
        let deadline = Date.now + seconds
        while !done(), .now < deadline { try await Task.sleep(for: .seconds(0.3)) }
    }

    private func newPhone() async throws -> (AppModel, Unlock) {
        shop = try SKTestSession(configurationFileNamed: "Cyclamen")
        shop.resetToDefaultState()
        shop.disableDialogs = true
        shop.clearTransactions()
        // A purchase from a robot that used this simulator before can take a moment to go.
        for _ in 0..<40 {
            var isEmpty = true
            for await _ in Transaction.currentEntitlements { isEmpty = false }
            if isEmpty { break }
            shop.clearTransactions()
            try await Task.sleep(for: .seconds(0.25))
        }
        try Store.save(Saved())
        let model = AppModel(), unlock = Unlock(model)
        await unlock.fetchPrice()
        // Seen on 26.3 to 26.5 and at times on 27.2: the simulator's App Store never answers.
        if #available(iOS 26.3, *), unlock.status == .unreachable { throw XCTSkip("This simulator's App Store doesn't answer") }
        return (model, unlock)
    }

    override func tearDown() async throws { shop?.clearTransactions() }

    func testPayingStartsThePlanAndSticks() async throws {
        let (_, unlock) = try await newPhone()
        XCTAssertEqual(unlock.status, .ready(price: "$4.99"))
        await unlock.pay()
        XCTAssertNil(unlock.notice)
        XCTAssertTrue(try Store.load().isPaid(at: .now))
    }

    func testARefundEndsThePlan() async throws {
        let (model, unlock) = try await newPhone()
        XCTAssertNil(model.save(Period(start: model.today - 12, end: model.today - 8)))
        await unlock.pay()
        let payment = try XCTUnwrap(shop.allTransactions().last)
        try shop.refundTransaction(identifier: payment.identifier)
        let deadline = Date.now + 10
        while model.paid, .now < deadline {
            try await Task.sleep(for: .seconds(0.4))
            await unlock.check()
        }
        XCTAssertFalse(model.paid)
        XCTAssertEqual(model.journal.periods.count, 1, "the person's dates stay")
    }

    func testNoRecordFromAppleChangesNothing() async throws {
        let (model, unlock) = try await newPhone()
        model.change { $0.plan = self.on }
        await unlock.check()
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
        XCTAssertEqual(unlock.notice, "Waiting for approval. It starts by itself once approved.")
        XCTAssertEqual(unlock.status, .ready(price: "$4.99"))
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
        XCTAssertEqual(unlock.status, .ready(price: "$4.99"), "they can try again")
        // Asking Apple again, the way Restore and the next opening do, must not start it either.
        for _ in 0..<10 {
            await unlock.check()
            XCTAssertFalse(model.paid, "a refused purchase started the plan")
            try await Task.sleep(for: .seconds(0.5))
        }
        let next = AppModel()
        await Unlock(next).check()
        XCTAssertFalse(next.paid, "a refused purchase started the plan at the next opening")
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
        XCTAssertEqual(unlock.status, .ready(price: "$4.99"))
    }

    func testAFailedPaymentStartsNothing() async throws {
        let (model, unlock) = try await newPhone()
        try await shop.setSimulatedError(.generic(.networkError(URLError(.networkConnectionLost))), forAPI: .purchase)
        await unlock.pay()
        XCTAssertFalse(model.paid)
        XCTAssertEqual(unlock.notice, "The payment did not go through, so nothing was started. Please try again.")
        // Setting the error to nil isn't enough for purchases: the simulator goes on failing them.
        shop.resetToDefaultState()
        shop.disableDialogs = true
        unlock.notice = nil
        await unlock.pay()
        XCTAssertTrue(model.paid, "notice: \(unlock.notice ?? "none"), status: \(unlock.status)")
    }

    func testTheStoreCantBeReached() async throws {
        _ = try await newPhone()
        try await shop.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .loadProducts)
        let model = AppModel(), unlock = Unlock(model)
        model.change { $0.plan = self.on }
        await unlock.fetchPrice()
        XCTAssertEqual(unlock.status, .unreachable)
        XCTAssertTrue(model.paid, "someone who paid keeps the plan")
        try await shop.setSimulatedError(nil, forAPI: .loadProducts)
        await unlock.fetchPrice()
        XCTAssertEqual(unlock.status, .ready(price: "$4.99"))
    }

    func testRestoring() async throws {
        let (model, unlock) = try await newPhone()
        await unlock.restore()
        XCTAssertEqual(unlock.notice, "This Apple Account has no active plan for this app.")
        await unlock.pay()
        // A fresh install knows nothing about the payment.
        try Store.save(Saved())
        model.load()
        XCTAssertFalse(model.paid)
        await unlock.restore()
        XCTAssertTrue(model.paid)
        XCTAssertEqual(unlock.notice, "Restored. Cyclamen Plus is on.")
    }

    // MARK: Later months

    /// A phone with a plan, and two periods logged.
    private func subscriber() async throws -> (AppModel, Unlock) {
        let (model, unlock) = try await newPhone()
        unlock.start()
        XCTAssertNil(model.save(Period(start: model.today - 40, end: model.today - 36)))
        XCTAssertNil(model.save(Period(start: model.today - 12, end: model.today - 8)))
        await unlock.pay()
        XCTAssertTrue(model.paid)
        return (model, unlock)
    }

    private func keepAsking(_ unlock: Unlock, _ seconds: TimeInterval = 20, until done: () -> Bool) async throws {
        let deadline = Date.now + seconds
        while !done(), .now < deadline {
            try await Task.sleep(for: .seconds(0.5))
            await unlock.check()
        }
    }

    func testThePlanEndsAndEveryDateStays() async throws {
        let (model, unlock) = try await subscriber()
        let before = model.journal
        try shop.expireSubscription(productIdentifier: Unlock.productID)
        try await keepAsking(unlock) { !model.paid }
        XCTAssertFalse(model.paid)
        XCTAssertEqual(model.journal, before)
        XCTAssertEqual(try SavedCopy.read(SavedCopy.write(model.journal)).periods, before.periods, "a copy can still be saved")
        XCTAssertNotNil(model.estimate.nextPeriod, "the free screens still work")
        await unlock.pay()
        XCTAssertTrue(model.paid, "they can come back")
    }

    /// The plan runs out by itself, with months of 30 seconds, because ending it by hand behaves differently on iOS 27.
    func testComingBackAfterThePlanRanOutBuysANewMonth() async throws {
        let (model, unlock) = try await newPhone()
        shop.timeRate = .oneRenewalEveryThirtySeconds
        unlock.start()
        await unlock.pay()
        XCTAssertTrue(model.paid)
        try shop.disableAutoRenewForTransaction(identifier: XCTUnwrap(shop.allTransactions().last).identifier)
        try await keepAsking(unlock, 120) { !model.paid }
        XCTAssertFalse(model.paid, "the month never ended")
        let before = shop.allTransactions().count
        await unlock.pay()
        XCTAssertNil(unlock.notice)
        XCTAssertTrue(model.paid, "they can't come back")
        XCTAssertEqual(shop.allTransactions().count, before + 1, "exactly one new month is sold")
    }

    /// The plan ended, or was paid back, while the app was closed. The file on the phone still says it is on.
    func testOpeningTheAppNoticesThatThePlanIsOver() async throws {
        let (model, unlock) = try await newPhone()
        await unlock.pay()
        XCTAssertTrue(model.paid)
        try shop.expireSubscription(productIdentifier: Unlock.productID)
        try await keepAsking(unlock) { !model.paid }
        XCTAssertFalse(model.paid)
        let next = AppModel()
        next.change { $0.plan = self.on }
        XCTAssertTrue(next.paid)
        let opened = Unlock(next)
        opened.start(listens: false)
        try await wait(20) { !next.paid && opened.status == .ready(price: "$4.99") }
        XCTAssertFalse(next.paid, "a plan that ended is still on after opening the app")
        XCTAssertEqual(opened.status, .ready(price: "$4.99"), "the price is asked for at opening")
    }

    /// The other way round: a renewal this phone hasn't heard of.
    func testOpeningTheAppFindsThePlan() async throws {
        let (_, unlock) = try await newPhone()
        await unlock.pay()
        try Store.save(Saved())
        let next = AppModel()
        XCTAssertFalse(next.paid)
        let opened = Unlock(next)
        opened.start(listens: false)
        try await wait(20) { next.paid }
        XCTAssertTrue(next.paid)
    }

    func testOpeningTheAppAsksWhichCountryTheStoreIsIn() async throws {
        let (_, _) = try await newPhone()
        shop.storefront = "DEU"
        let model = AppModel(), unlock = Unlock(model)
        XCTAssertTrue(model.mayShowFertileWindow)
        unlock.start()
        try await wait(20) { !model.mayShowFertileWindow }
        XCTAssertFalse(model.mayShowFertileWindow)
        shop.storefront = "USA"
        try await wait(20) { model.mayShowFertileWindow }
        XCTAssertTrue(model.mayShowFertileWindow, "moving to another store counts while the app is open")
    }

    func testCancellingKeepsThePaidMonth() async throws {
        let (model, unlock) = try await subscriber()
        XCTAssertEqual(model.saved.plan?.renews, true)
        try shop.disableAutoRenewForTransaction(identifier: XCTUnwrap(shop.allTransactions().last).identifier)
        try await keepAsking(unlock) { model.saved.plan?.renews == false }
        XCTAssertEqual(model.saved.plan?.renews, false)
        XCTAssertTrue(model.paid)
    }

    func testARenewalMovesTheDate() async throws {
        let (model, unlock) = try await subscriber()
        let first = try XCTUnwrap(model.saved.plan?.until)
        try shop.forceRenewalOfSubscription(productIdentifier: Unlock.productID)
        try await keepAsking(unlock) { (model.saved.plan?.until ?? first) > first }
        XCTAssertGreaterThan(try XCTUnwrap(model.saved.plan?.until), first)
        XCTAssertTrue(model.paid)
    }

    func testAFailedCardGetsTimeFirst() async throws {
        let (model, unlock) = try await subscriber()
        shop.billingGracePeriodIsEnabled = true
        shop.shouldEnterBillingRetryOnRenewal = true
        try shop.forceRenewalOfSubscription(productIdentifier: Unlock.productID)
        try await keepAsking(unlock) { model.saved.plan?.paymentProblem == true }
        XCTAssertEqual(model.saved.plan?.paymentProblem, true)
        XCTAssertTrue(model.paid, "Plus stays on while Apple tries the card again")
    }

    func testAFailedCardWithNoTimeLeftGoesBackToFree() async throws {
        let (model, unlock) = try await subscriber()
        shop.billingGracePeriodIsEnabled = false
        shop.shouldEnterBillingRetryOnRenewal = true
        try shop.forceRenewalOfSubscription(productIdentifier: Unlock.productID)
        try await keepAsking(unlock) { !model.paid }
        XCTAssertFalse(model.paid)
        XCTAssertEqual(model.journal.periods.count, 2)
    }
}
