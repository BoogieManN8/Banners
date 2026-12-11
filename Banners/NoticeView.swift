//
//  NoticeView.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 10/12/2026.
//

import UIKit

/// An inline note under a form field or card: icon plus caption text. Hidden while `text` is nil; setting it fades in or out.
@MainActor
public final class NoticeView: UIView {
    public enum Style: Sendable {
        case plain, info, warning, error

        public var symbol: String? {
            switch self {
            case .plain: nil
            case .info: "info.circle.fill"
            case .warning: "exclamationmark.triangle.fill"
            case .error: "xmark.octagon.fill"
            }
        }

        @MainActor public var color: UIColor {
            switch self {
            case .plain: Banner.theme.message
            case .info: Banner.theme.noticeInfo
            case .warning: Banner.theme.noticeWarning
            case .error: Banner.theme.noticeError
            }
        }

        @MainActor public var textColor: UIColor { self == .error ? Banner.theme.noticeError : Banner.theme.message }
    }

    public var style: Style {
        didSet { applyStyle() }
    }

    public var text: String? {
        didSet {
            if let text { label.text = text }
            accessibilityLabel = text
            Motion.reveal(self, text != nil)
        }
    }

    private let icon = UIImageView()
    private let label = BannerLabel(font: Banner.theme.messageFont)
    private let row = UIStackView()

    public init(style: Style) {
        self.style = style
        super.init(frame: .zero)
        setupLayout()
        applyStyle()
        isHidden = true
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setupLayout() {
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        icon.contentMode = .center
        icon.widthAnchor.constraint(equalToConstant: 20).isActive = true
        [icon, label].forEach(row.addArrangedSubview)
        row.spacing = Layout.xs
        row.alignment = .top
        addSubviews(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    private func applyStyle() {
        icon.image = style.symbol.flatMap { UIImage(systemName: $0) }
        icon.isHidden = icon.image == nil
        icon.tintColor = style.color
        label.textColor = style.textColor
    }
}
