//
//  BannerViewTests.swift
//  BannersTests
//
//  Created by Tengiz Kiknadze on 04/12/2026.
//

import UIKit
import XCTest
@testable import Banners

@MainActor
final class BannerViewTests: XCTestCase {
    // every mix of message and action
    private func samples() -> [BannerView] {
        [
            BannerView(style: .error, title: "Order not placed", message: "Connection lost. Try again.", action: .init(title: "Retry") {}),
            BannerView(style: .success, title: "Order cancelled", message: nil, action: .init(title: "Undo") {}),
            BannerView(style: .warning, title: "Price moved", message: "BTC/USDT changed more than 2% since you opened the form.", action: nil),
            BannerView(style: .info, title: "Markets update every second", message: nil, action: nil),
        ]
    }

    func testEveryBannerFillsTheWidth() {
        for screen in [375.0, 430.0] {
            for size in [UIContentSizeCategory.large, .accessibilityExtraLarge] {
                for banner in samples() {
                    let root = UIView(frame: CGRect(x: 0, y: 0, width: screen, height: 800))
                    root.traitOverrides.preferredContentSizeCategory = size
                    banner.pin(in: root)
                    root.layoutIfNeeded()
                    XCTAssertEqual(banner.bounds.width, screen - 2 * Layout.m, "\(banner.style) \(size.rawValue)")
                }
            }
        }
    }

    func testWidthStopsAtTheThemeMaximum() {
        let root = UIView(frame: CGRect(x: 0, y: 0, width: 1024, height: 800))
        let banner = BannerView(style: .info, title: "Saved", message: nil, action: nil)
        banner.pin(in: root)
        XCTAssertEqual(banner.bounds.width, Banner.theme.maxWidth)
    }

    func testActionButtonIsItsOwnAccessibilityElement() throws {
        let plain = BannerView(style: .info, title: "Saved", message: nil, action: nil)
        let withAction = BannerView(style: .error, title: "Failed", message: "Try again", action: .init(title: "Retry") {})
        XCTAssertEqual(plain.accessibilityElements?.count, 1)
        let elements = try XCTUnwrap(withAction.accessibilityElements as? [UIView])
        XCTAssertEqual(elements.map(\.accessibilityIdentifier), ["banner.error", "banner.action"])
        XCTAssertEqual(withAction.announcement, "Failed. Try again")
    }

    func testHintSaysOpenOnlyWhenThereIsATapHandler() throws {
        let plain = BannerView(style: .info, title: "Saved", message: nil, action: nil)
        let tappable = BannerView(style: .info, title: "Order filled", message: nil, action: nil, onTap: {})
        let plainElement = try XCTUnwrap(plain.accessibilityElements?.first as? UIView)
        let tappableElement = try XCTUnwrap(tappable.accessibilityElements?.first as? UIView)
        XCTAssertEqual(plainElement.accessibilityHint, "Double tap to dismiss")
        XCTAssertEqual(tappableElement.accessibilityHint, "Double tap to open")
    }

    func testExpandShowsTheWholeMessageUpToHalfTheScreen() {
        let root = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        let medium = BannerView(style: .warning, title: "Price moved", message: String(repeating: "The price moved. ", count: 12), action: nil)
        medium.pin(in: root)
        let collapsed = medium.bounds.height
        medium.expand()
        XCTAssertGreaterThan(medium.bounds.height, collapsed)
        XCTAssert(medium.readMore.isHidden)
        let long = BannerView(style: .error, title: "Order not placed", message: String(repeating: "Connection lost. ", count: 300), action: nil)
        long.pin(in: root)
        long.expand()
        XCTAssertLessThanOrEqual(long.bounds.height, root.bounds.height / 2)
        XCTAssertFalse(long.readMore.isHidden)
        XCTAssertEqual(long.accessibilityElements?.count, 2)
    }

    // swipe and tap both end here: the banner slides past the top edge, not only fades
    func testLiftOutMovesFullyOffScreen() {
        let root = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 800))
        let banner = BannerView(style: .info, title: "Saved", message: nil, action: nil)
        banner.pin(in: root)
        banner.liftOut {}
        XCTAssertLessThan(banner.frame.maxY, 0)
    }

    func testDragFollowsUpwardAndResistsDownward() {
        let root = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 800))
        let banner = BannerView(style: .info, title: "Saved", message: nil, action: nil)
        banner.pin(in: root)
        banner.drag(to: -30)
        XCTAssertEqual(banner.transform.ty, -30)
        banner.drag(to: 30)
        XCTAssertGreaterThan(banner.transform.ty, 0)
        XCTAssertLessThan(banner.transform.ty, 30)
    }
}
