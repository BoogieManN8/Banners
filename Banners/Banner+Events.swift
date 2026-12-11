//
//  Banner+Events.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 04/12/2026.
//

import UIKit
import UniformTypeIdentifiers

/// Banners for common events: errors, favorites, copy.
extension Banner {
    public struct Content: Equatable, Sendable {
        public let style: Style
        public let title: String
        public let message: String?

        public init(style: Style, title: String, message: String?) {
            self.style = style
            self.title = title
            self.message = message
        }
    }

    /// The app's own error words; return nil to fall back to the generic error banner.
    public static var errorContent: @MainActor (Error) -> Content? = { _ in nil }

    /// Whether a second try may pass, e.g. a failed connection or a server fault. Default: never.
    public static var retryable: @MainActor (Error) -> Bool = { _ in false }

    public static func content(for error: Error) -> Content {
        errorContent(error) ?? Content(style: .error, title: theme.strings.genericErrorTitle, message: (error as? LocalizedError)?.errorDescription)
    }

    public static func isRetryable(_ error: Error) -> Bool {
        retryable(error)
    }

    /// `retry` adds a Retry button when the error is retryable. Pass it for read calls only, never for orders or withdrawals.
    public static func show(_ error: Error, title: String? = nil, retry: (@MainActor () -> Void)? = nil) {
        let content = content(for: error)
        let action = retry.flatMap { isRetryable(error) ? Action(title: theme.strings.retry, handler: $0) : nil }
        show(content.style, title: title ?? content.title, message: content.message, action: action)
    }

    public static func favorite(added: Bool, undo: @escaping @MainActor () -> Void) {
        let strings = theme.strings
        show(.info, title: added ? strings.addedToFavorites : strings.removedFromFavorites, action: Action(title: strings.undo, handler: undo))
    }

    public static func copy(_ text: String, title: String? = nil, expiresAfter: TimeInterval? = nil) {
        if let expiresAfter {
            UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]], options: [.expirationDate: Date().addingTimeInterval(expiresAfter)])
        } else {
            UIPasteboard.general.string = text
        }
        show(.success, title: title ?? theme.strings.copied)
    }

    /// The window under the banners, walked up to its top presented screen.
    public static func topViewController() -> UIViewController? {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        let visible = windows.filter { !$0.isHidden && $0.windowLevel <= .alert && $0.rootViewController != nil }
        guard var top = visible.max(by: { $0.windowLevel < $1.windowLevel })?.rootViewController else { return nil }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        return top
    }
}
