//
//  Banner+SwiftUI.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 12/12/2026.
//

import SwiftUI

extension View {
    public func bannerError<E: Error>(_ error: Binding<E?>, title: String? = nil, retry: (@MainActor () -> Void)? = nil) -> some View {
        onChange(of: error.wrappedValue != nil, initial: true) { _, isSet in
            guard isSet, let value = error.wrappedValue else { return }
            Banner.show(value, title: title, retry: retry)
            error.wrappedValue = nil
        }
    }
}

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
