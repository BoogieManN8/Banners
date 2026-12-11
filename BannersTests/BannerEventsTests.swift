//
//  BannerEventsTests.swift
//  BannersTests
//
//  Created by Tengiz Kiknadze on 12/12/2026.
//

import UIKit
import XCTest
@testable import Banners

@MainActor
final class BannerEventsTests: XCTestCase {
    struct Described: LocalizedError {
        var errorDescription: String? { "Not enough balance for this order." }
    }

    struct Plain: Error {}

    enum AppError: Error { case offline, rateLimited }

    override func tearDown() async throws {
        Banner.errorContent = { _ in nil }
        Banner.retryable = { _ in false }
        Banner.theme = BannerTheme()
    }

    func testUnmappedErrorsGetTheGenericBanner() {
        XCTAssertEqual(Banner.content(for: Described()), .init(style: .error, title: "Something went wrong", message: "Not enough balance for this order."))
        XCTAssertEqual(Banner.content(for: Plain()), .init(style: .error, title: "Something went wrong", message: nil))
        XCTAssertFalse(Banner.isRetryable(Plain()))
    }

    func testAppMappingWinsAndFallsBackPerError() {
        Banner.errorContent = { error in
            switch error {
            case AppError.offline: .init(style: .error, title: "No connection", message: nil)
            case AppError.rateLimited: .init(style: .warning, title: "Too many requests", message: "Try again in a moment.")
            default: nil
            }
        }
        Banner.retryable = { ($0 as? AppError) == .offline }
        XCTAssertEqual(Banner.content(for: AppError.rateLimited).style, .warning)
        XCTAssertEqual(Banner.content(for: AppError.offline).title, "No connection")
        XCTAssertEqual(Banner.content(for: Described()).title, "Something went wrong")
        XCTAssert(Banner.isRetryable(AppError.offline))
        XCTAssertFalse(Banner.isRetryable(AppError.rateLimited))
    }

    func testGenericTitleComesFromTheTheme() {
        Banner.theme.strings.genericErrorTitle = "Ошибка"
        XCTAssertEqual(Banner.content(for: Plain()).title, "Ошибка")
    }

    func testErrorsStayLongestAndOnlySuccessAndErrorBuzz() {
        XCTAssertGreaterThan(Banner.Style.error.duration, Banner.Style.warning.duration)
        XCTAssertGreaterThan(Banner.Style.warning.duration, Banner.Style.success.duration)
        XCTAssertEqual(Banner.Style.info.duration, Banner.Style.success.duration)
        XCTAssertGreaterThan(Banner.expandedDuration, Banner.Style.error.duration)
        XCTAssertNil(Banner.Style.info.haptic)
        XCTAssertNil(Banner.Style.warning.haptic)
        XCTAssertEqual(Banner.Style.error.haptic, .error)
        XCTAssertEqual(Banner.Style.success.haptic, .success)
    }

    func testTintsFollowTheTheme() {
        Banner.theme.error = .red
        Banner.theme.success = .green
        Banner.theme.warning = .yellow
        Banner.theme.info = .gray
        XCTAssertEqual(Banner.Style.allCases.map(\.tint), [.red, .green, .yellow, .gray])
    }

    func testThemeDefaults() {
        let theme = BannerTheme()
        XCTAssertEqual(theme.cornerRadius, 14)
        XCTAssertEqual(theme.sheetCornerRadius, 32)
        XCTAssertEqual(theme.maxWidth, 480)
        XCTAssertEqual(theme.interfaceStyle, .unspecified)
        XCTAssertEqual(theme.strings.readMore, "Read more")
        XCTAssertEqual(theme.strings.retry, "Retry")
        XCTAssertEqual(theme.error, .systemRed)
        XCTAssertEqual(theme.accent, .tintColor)
    }

    func testNoticeStyles() {
        Banner.theme.message = .gray
        Banner.theme.noticeError = .red
        Banner.theme.noticeWarning = .orange
        XCTAssertNil(NoticeView.Style.plain.symbol)
        XCTAssertEqual(NoticeView.Style.warning.color, .orange)
        XCTAssertEqual(NoticeView.Style.warning.textColor, .gray)
        XCTAssertEqual(NoticeView.Style.error.textColor, .red)
        XCTAssertEqual(NoticeView.Style.plain.color, .gray)
    }

    func testNoticeHidesWithoutText() {
        let notice = NoticeView(style: .warning)
        XCTAssert(notice.isHidden)
        notice.text = "Send only USDT on TRON"
        XCTAssertEqual(notice.accessibilityLabel, "Send only USDT on TRON")
        notice.style = .error
        XCTAssertEqual(notice.style, .error)
    }
}
