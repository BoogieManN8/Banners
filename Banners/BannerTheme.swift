//
//  BannerTheme.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 12/12/2026.
//

import UIKit

/// Colors, fonts, sizes and words for banners, the message sheet and notices.
/// Defaults are system values; an app sets `Banner.theme` once at launch, before any banner or notice is built.
public struct BannerTheme {
    // banner icon tints, one per `Banner.Style`
    public var error: UIColor = .systemRed
    public var success: UIColor = .systemGreen
    public var warning: UIColor = .systemYellow
    public var info: UIColor = .secondaryLabel

    // banner card and message sheet
    public var background: UIColor = .secondarySystemBackground
    public var border: UIColor = .separator
    public var title: UIColor = .label
    public var message: UIColor = .secondaryLabel
    /// The action button and "Read more".
    public var accent: UIColor = .tintColor

    // `NoticeView` tints; `.plain` and non-error text use `message`
    public var noticeInfo: UIColor = .systemBlue
    public var noticeWarning: UIColor = .systemOrange
    public var noticeError: UIColor = .systemRed

    public var titleFont = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 14, weight: .medium))
    public var messageFont = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13, weight: .regular))
    /// The action button and "Read more".
    public var actionFont = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
    public var sheetTitleFont = UIFont.systemFont(ofSize: 22, weight: .bold)
    public var sheetBodyFont = UIFontMetrics(forTextStyle: .body).scaledFont(for: .systemFont(ofSize: 17, weight: .regular))

    public var cornerRadius: CGFloat = 14
    public var sheetCornerRadius: CGFloat = 32
    public var maxWidth: CGFloat = 480
    /// The banner window's appearance; `.unspecified` follows the app.
    public var interfaceStyle: UIUserInterfaceStyle = .unspecified

    public var strings = Strings()

    public struct Strings {
        public var readMore = "Read more"
        public var retry = "Retry"
        public var undo = "Undo"
        public var copied = "Copied"
        public var addedToFavorites = "Added to favorites"
        public var removedFromFavorites = "Removed from favorites"
        public var genericErrorTitle = "Something went wrong"
        public var dismissHint = "Double tap to dismiss"
        public var openHint = "Double tap to open"

        public init() {}
    }

    public init() {}
}
