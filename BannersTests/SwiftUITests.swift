//
//  SwiftUITests.swift
//  BannersTests
//
//  Created by Tengiz Kiknadze on 12/12/2026.
//

import SwiftUI
import XCTest
@testable import Banners

@MainActor
final class SwiftUITests: XCTestCase {
    struct Failure: Error {}
    enum LoginError: Error { case locked }

    override func tearDown() async throws {
        Banner.theme = BannerTheme()
        Banner.errorContent = { _ in nil }
    }

    func testSceneLookupPrefersForegroundActiveThenInactive() {
        typealias Scene = (name: String, state: UIScene.ActivationState)
        let pick = { (scenes: [Scene]) in BannerPresenter.preferred(scenes, state: \.state)?.name }
        XCTAssertEqual(pick([("bg", .background), ("inactive", .foregroundInactive), ("active", .foregroundActive)]), "active")
        XCTAssertEqual(pick([("bg", .background), ("inactive", .foregroundInactive)]), "inactive")
        XCTAssertEqual(pick([("unattached", .unattached), ("bg", .background)]), "unattached")
        XCTAssertNil(pick([]))
    }

    // MARK: - bannerError

    @Observable final class Model {
        var error: Failure?
        var loginError: LoginError?
    }

    private struct Host: View {
        @Bindable var model: Model
        var body: some View {
            Color.clear
                .bannerError($model.error)
                .bannerError($model.loginError, title: "Not signed in")
        }
    }

    /// Hosts the view in a window and lets SwiftUI run its updates.
    private func host(_ model: Model) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        window.rootViewController = UIHostingController(rootView: Host(model: model))
        window.isHidden = false
        settle()
        return window
    }

    private func settle() {
        for _ in 0..<3 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
    }

    func testBannerErrorShowsEachErrorOnceAndClearsTheBinding() {
        var shown: [Error] = []
        Banner.errorContent = { shown.append($0); return nil }
        let model = Model()
        let window = host(model)
        XCTAssert(shown.isEmpty)

        model.error = Failure()
        settle()
        XCTAssertEqual(shown.count, 1)
        XCTAssert(shown.last is Failure)
        XCTAssertNil(model.error)

        model.error = Failure()
        settle()
        XCTAssertEqual(shown.count, 2)
        XCTAssertNil(model.error)

        model.loginError = .locked
        settle()
        XCTAssertEqual(shown.count, 3)
        XCTAssert(shown.last is LoginError)
        XCTAssertNil(model.loginError)
        Banner.dismiss()
        window.isHidden = true
    }

    func testBannerErrorShowsAnErrorAlreadySetOnAppear() {
        var shown = 0
        Banner.errorContent = { _ in shown += 1; return nil }
        let model = Model()
        model.error = Failure()
        let window = host(model)
        XCTAssertEqual(shown, 1)
        XCTAssertNil(model.error)
        Banner.dismiss()
        window.isHidden = true
    }

    // MARK: - Notice

    private func render(_ notice: Notice, width: CGFloat = 300) -> UIImage? {
        let renderer = ImageRenderer(content: notice.frame(width: width))
        renderer.scale = 1
        return renderer.uiImage
    }

    func testNoticeIsEmptyWithoutText() {
        let size = UIHostingController(rootView: Notice(nil, style: .error)).sizeThatFits(in: CGSize(width: 300, height: 1000))
        XCTAssertEqual(size.height, 0)
    }

    func testNoticeWrapsLongText() {
        let fit = { (text: String) in UIHostingController(rootView: Notice(text, style: .warning)).sizeThatFits(in: CGSize(width: 200, height: 1000)).height }
        let short = fit("Memo required")
        XCTAssertGreaterThan(short, 0)
        XCTAssertGreaterThan(fit(String(repeating: "Send only USDT on TRON. ", count: 6)), short * 2)
    }

    func testNoticeStylesUseTheThemeColors() {
        var theme = BannerTheme()
        theme.noticeInfo = UIColor(red: 0, green: 0, blue: 1, alpha: 1)
        theme.noticeWarning = UIColor(red: 1, green: 1, blue: 0, alpha: 1)
        theme.noticeError = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        theme.message = UIColor(red: 0, green: 1, blue: 0, alpha: 1)
        Banner.theme = theme
        let cases: [(NoticeView.Style, iconColor: [UInt8], hasIcon: Bool)] = [
            (.plain, [0, 255, 0], false),
            (.info, [0, 0, 255], true),
            (.warning, [255, 255, 0], true),
            (.error, [255, 0, 0], true),
        ]
        for (style, color, hasIcon) in cases {
            let pixels = try? XCTUnwrap(render(Notice("Memo required", style: style))).pixels()
            XCTAssert(pixels?.contains(color) ?? false, "\(style) misses its color")
            XCTAssertEqual(style.symbol != nil, hasIcon)
        }
        // plain and info text is the message color, error text the error color
        XCTAssert(render(Notice("Memo", style: .info))?.pixels().contains([0, 255, 0]) ?? false)
        XCTAssertFalse(render(Notice("Memo", style: .error))?.pixels().contains([0, 255, 0]) ?? true)
    }
}

private extension UIImage {
    /// Opaque RGB values found in the image.
    func pixels() -> Set<[UInt8]> {
        guard let cgImage else { return [] }
        let width = cgImage.width, height = cgImage.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return Set(stride(from: 0, to: data.count, by: 4).compactMap { data[$0 + 3] == 255 ? Array(data[$0..<$0 + 3]) : nil })
    }
}
