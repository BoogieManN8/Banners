//
//  Banner.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 04/12/2026.
//

import UIKit

/// In-app message banner that drops in from the top, above every screen and sheet.
/// `Banner.show(.error, title: "Order failed", message: "Try again", action: .init(title: "Retry") { ... }, onTap: { ... })`
/// A banner shown while another is on screen waits in a short queue (see `BannerPresenter`).
/// A tap on the body dismisses and then runs `onTap`, if given; the action button runs only its own handler.
@MainActor
public enum Banner {
    /// After a long press shows the whole message, the banner waits longer once the finger lifts.
    public static let expandedDuration: TimeInterval = 6

    public static var theme = BannerTheme()

    /// Banners stay until swiped or tapped, for UI tests.
    public static var sticky = false

    public enum Style: String, CaseIterable, Sendable {
        case error, success, warning, info

        public var duration: TimeInterval {
            switch self {
            case .info, .success: 3
            case .warning: 4
            case .error: 5
            }
        }

        public var symbol: String {
            switch self {
            case .error: "xmark.octagon.fill"
            case .success: "checkmark.circle.fill"
            case .warning: "exclamationmark.triangle.fill"
            case .info: "info.circle.fill"
            }
        }

        @MainActor public var tint: UIColor {
            switch self {
            case .error: Banner.theme.error
            case .success: Banner.theme.success
            case .warning: Banner.theme.warning
            case .info: Banner.theme.info
            }
        }

        public var haptic: UINotificationFeedbackGenerator.FeedbackType? {
            switch self {
            case .error: .error
            case .success: .success
            case .warning, .info: nil
            }
        }
    }

    public struct Action {
        public let title: String
        public let handler: @MainActor () -> Void

        public init(title: String, handler: @escaping @MainActor () -> Void) {
            self.title = title
            self.handler = handler
        }
    }

    public static func show(_ style: Style, title: String, message: String? = nil, action: Action? = nil, onTap: (@MainActor () -> Void)? = nil) {
        BannerPresenter.shared.show(BannerView(style: style, title: title, message: message, action: action, onTap: onTap))
    }

    public static func success(_ title: String, message: String? = nil) {
        show(.success, title: title, message: message)
    }

    public static func error(_ title: String, message: String? = nil) {
        show(.error, title: title, message: message)
    }

    public static func dismiss() {
        BannerPresenter.shared.dismiss()
    }
}
