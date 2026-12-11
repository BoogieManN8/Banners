//
//  PublicAPITests.swift
//  BannersTests
//
//  Created by Tengiz Kiknadze on 12/12/2026.
//

import UIKit
import XCTest
import Banners

/// Plain `import`, no `@testable`: every call shape the app uses must compile against the public API.
@MainActor
final class PublicAPITests: XCTestCase {
    struct Failure: Error {}

    func testEveryCallShapeTheAppUses() {
        var theme = BannerTheme()
        theme.error = .red
        theme.interfaceStyle = .dark
        theme.strings.retry = "Retry"
        Banner.theme = theme
        Banner.sticky = false
        Banner.errorContent = { _ in Banner.Content(style: .warning, title: "Session expired", message: "Sign in again.") }
        Banner.retryable = { _ in true }

        Banner.show(.info, title: "Coming soon")
        Banner.show(.success, title: "Order placed", message: "Buy 1 BTC") {}
        Banner.show(.error, title: "Order failed", message: Banner.content(for: Failure()).message, action: .init(title: "Retry") {})
        Banner.show(.error, title: "Order failed", action: Banner.Action(title: "Retry") {}, onTap: {})
        Banner.show(Failure())
        Banner.show(Failure()) {}
        Banner.show(Failure(), title: "Sign-in method not changed")
        Banner.show(Failure(), retry: {})
        Banner.success("Signed in")
        Banner.error("Sign-in failed", message: "Wrong email or password.")
        Banner.favorite(added: true) {}
        Banner.copy("uid", title: "UID copied")
        Banner.copy("address", expiresAfter: 60)
        Banner.copy("txid")
        _ = Banner.topViewController()
        Banner.dismiss()

        let content = Banner.content(for: Failure())
        XCTAssertEqual([content.style.rawValue, content.title, content.message], ["warning", "Session expired", "Sign in again."])
        XCTAssert(Banner.isRetryable(Failure()))
        XCTAssertEqual(Banner.Style.allCases.map(\.rawValue), ["error", "success", "warning", "info"])
        _ = Banner.Style.error.duration + Banner.expandedDuration
        _ = (Banner.Style.error.symbol, Banner.Style.error.tint, Banner.Style.error.haptic)

        let notice = NoticeView(style: .warning)
        notice.text = "Memo required"
        notice.style = .info
        let style: NoticeView.Style = .plain
        XCTAssertNil(style.symbol)
        _ = (style.color, style.textColor)

        Banner.theme = BannerTheme()
        Banner.errorContent = { _ in nil }
        Banner.retryable = { _ in false }
    }
}
