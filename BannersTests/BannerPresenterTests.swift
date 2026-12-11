//
//  BannerPresenterTests.swift
//  BannersTests
//
//  Created by Tengiz Kiknadze on 12/12/2026.
//

import UIKit
import XCTest
@testable import Banners

/// Runs scheduled work only when a test says so.
@MainActor
final class ManualClock {
    private(set) var delays: [TimeInterval] = []
    private var jobs: [(work: @MainActor () -> Void, cancelled: Bool)] = []

    func schedule(_ delay: TimeInterval, _ work: @escaping @MainActor () -> Void) -> () -> Void {
        delays.append(delay)
        jobs.append((work, false))
        let index = jobs.count - 1
        return { [weak self] in self?.jobs[index].cancelled = true }
    }

    var live: Int { jobs.filter { !$0.cancelled }.count }

    func fireAll() {
        for index in jobs.indices where !jobs[index].cancelled { fire(index) }
    }

    /// Runs one job even if it was cancelled.
    func fire(_ index: Int) {
        jobs[index].cancelled = true
        jobs[index].work()
    }
}

@MainActor
final class BannerPresenterTests: XCTestCase {
    var root: UIView!
    var clock: ManualClock!
    var presenter: BannerPresenter!

    override func setUp() async throws {
        root = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        clock = ManualClock()
        let root = root!, clock = clock!
        presenter = BannerPresenter(container: { root }, schedule: clock.schedule)
        Banner.sticky = false
    }

    private func banner(_ style: Banner.Style = .info, _ title: String, message: String? = nil, action: Banner.Action? = nil, onTap: (@MainActor () -> Void)? = nil) -> BannerView {
        BannerView(style: style, title: title, message: message, action: action, onTap: onTap)
    }

    /// Lift-out completion runs after the animation; outside a window that is the next run loop turn.
    private func settle() {
        RunLoop.main.run(until: Date())
        RunLoop.main.run(until: Date())
    }

    func testSecondBannerWaitsInsteadOfReplacingTheFirst() {
        let first = banner(.success, "Order placed")
        presenter.show(first)
        presenter.show(banner(.error, "Order rejected"))
        presenter.show(banner(.error, "Order rejected"))
        XCTAssertNotNil(first.superview)
        XCTAssert(presenter.current === first)
        XCTAssertEqual(presenter.queue.count, 1)
        presenter.dismiss()
        XCTAssert(presenter.queue.isEmpty)
        XCTAssertNil(presenter.current)
    }

    func testSameTextAsTheOneOnScreenIsDropped() {
        presenter.show(banner(.error, "Failed", message: "Try again"))
        presenter.show(banner(.warning, "Failed", message: "Try again"))
        XCTAssert(presenter.queue.isEmpty)
    }

    func testQueueKeepsTheNewestThree() {
        presenter.show(banner(.info, "On screen"))
        for index in 1...5 { presenter.show(banner(.info, "Queued \(index)")) }
        XCTAssertEqual(presenter.queue.map(\.title), ["Queued 3", "Queued 4", "Queued 5"])
    }

    func testTimerDismissesThenTheNextQueuedShows() {
        let first = banner(.success, "First")
        let second = banner(.error, "Second")
        presenter.show(first)
        presenter.show(second)
        XCTAssertEqual(clock.delays, [Banner.Style.success.duration])
        clock.fireAll()
        XCTAssertNil(presenter.current)
        settle()
        XCTAssertNil(first.superview)
        XCTAssert(presenter.current === second)
        XCTAssertEqual(clock.delays.last, Banner.Style.error.duration)
    }

    func testExpandedBannerWaitsTheLongerDelay() {
        let long = banner(.info, "Long", message: String(repeating: "Some words. ", count: 40))
        presenter.show(long)
        long.expand()
        presenter.scheduleDismiss()
        XCTAssertEqual(clock.delays.last, Banner.expandedDuration)
        XCTAssertEqual(clock.live, 1)
    }

    func testStickyBannersHaveNoTimer() {
        Banner.sticky = true
        defer { Banner.sticky = false }
        presenter.show(banner(.error, "Stays"))
        XCTAssert(clock.delays.isEmpty)
    }

    func testStaleTimerDoesNotDismissTheNextBanner() {
        let first = banner(.info, "First")
        presenter.show(first)
        presenter.tapped(first)
        settle()
        let second = banner(.info, "Second")
        presenter.show(second)
        // the first banner's timer fires late, as if its cancel lost the race
        clock.fire(0)
        XCTAssert(presenter.current === second)
    }

    func testRescheduleCancelsTheOldTimer() {
        presenter.show(banner(.info, "Held"))
        presenter.scheduleDismiss()
        XCTAssertEqual(clock.delays.count, 2)
        XCTAssertEqual(clock.live, 1)
    }

    func testActionDismissesBeforeItsHandlerRuns() {
        var currentDuringHandler: BannerView?? = .none
        let action = Banner.Action(title: "Retry") { [unowned self] in currentDuringHandler = .some(presenter.current) }
        let shown = banner(.error, "Failed", action: action)
        presenter.show(shown)
        shown.onAction?()
        XCTAssertEqual(currentDuringHandler, .some(nil))
    }

    func testHandlerCanShowTheNextBanner() {
        let next = banner(.success, "Order placed")
        let shown = banner(.error, "Failed", action: .init(title: "Retry") { [unowned self] in presenter.show(next) })
        presenter.show(shown)
        shown.onAction?()
        XCTAssert(presenter.current === next)
        settle()
        XCTAssert(presenter.current === next)
        XCTAssertNotNil(next.superview)
    }

    func testTapRunsOnTapAfterDismiss() {
        var tapped = false
        let shown = banner(.info, "Order filled", onTap: { tapped = true })
        presenter.show(shown)
        presenter.tapped(shown)
        XCTAssert(tapped)
        XCTAssertNil(presenter.current)
    }

    func testRemoveIgnoresABannerThatIsNotOnScreen() {
        let shown = banner(.info, "On screen")
        presenter.show(shown)
        presenter.remove(banner(.info, "Other"))
        XCTAssert(presenter.current === shown)
    }

    // the production timer: a live job fires, a cancelled one does not
    func testDefaultTimerFiresUnlessCancelled() async throws {
        var fired: [String] = []
        _ = BannerPresenter.afterDelay(0.01) { fired.append("live") }
        let cancel = BannerPresenter.afterDelay(0.01) { fired.append("cancelled") }
        cancel()
        try await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertEqual(fired, ["live"])
    }

    func testAFastShortFlickDismissesButASlowNudgeDoesNot() {
        XCTAssertLessThan(BannerView.projected(-20, velocity: -800), -40)
        XCTAssertGreaterThan(BannerView.projected(-20, velocity: -20), -40)
    }
}
