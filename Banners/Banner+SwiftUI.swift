//
//  Banner+SwiftUI.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 12/12/2026.
//

import SwiftUI

extension View {
    /// Shows `error` as a banner when it becomes non-nil, then sets it back to nil, so the next error shows too.
    /// Words come from `Banner.errorContent`, like `Banner.show(_ error:title:retry:)`.
    public func bannerError<E: Error>(_ error: Binding<E?>, title: String? = nil, retry: (@MainActor () -> Void)? = nil) -> some View {
        onChange(of: error.wrappedValue != nil, initial: true) { _, isSet in
            guard isSet, let value = error.wrappedValue else { return }
            Banner.show(value, title: title, retry: retry)
            error.wrappedValue = nil
        }
    }
}

/// SwiftUI twin of `NoticeView`: icon plus caption text in the same theme colors and font. Shows nothing while `text` is nil; a change fades.
public struct Notice: View {
    private let text: String?
    private let style: NoticeView.Style

    public init(_ text: String?, style: NoticeView.Style) {
        self.text = text
        self.style = style
    }

    public var body: some View {
        ZStack {
            if let text {
                HStack(alignment: .top, spacing: Layout.xs) {
                    if let symbol = style.symbol {
                        Image(systemName: symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color(uiColor: style.color))
                            .frame(width: 20)
                    }
                    // shortcut: theme.messageFont is scaled once when the theme is made, so unlike NoticeView the text size does not follow a live Dynamic Type change; use UIFontMetrics per render if that matters
                    Text(text)
                        .font(Font(Banner.theme.messageFont as CTFont))
                        .foregroundStyle(Color(uiColor: style.textColor))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(text)
                .transition(.opacity)
            }
        }
        .animation(.default, value: text)
    }
}
