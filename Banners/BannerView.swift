//
//  BannerView.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 04/12/2026.
//

import UIKit

@MainActor
final class BannerView: UIView {
    let style: Banner.Style
    let title: String
    let message: String?
    let action: Banner.Action?
    let onTap: (@MainActor () -> Void)?
    var onAction: (() -> Void)?

    private let icon = UIImageView()
    private let titleLabel = BannerLabel(font: Banner.theme.titleFont)
    let messageLabel = BannerLabel(font: Banner.theme.messageFont)
    let readMore = BannerLabel(font: Banner.theme.actionFont, color: Banner.theme.accent, text: Banner.theme.strings.readMore)
    private let content = UIStackView()
    private let button = UIButton(configuration: .plain())

    init(style: Banner.Style, title: String, message: String?, action: Banner.Action?, onTap: (@MainActor () -> Void)? = nil) {
        self.style = style
        self.title = title
        self.message = message
        self.action = action
        self.onTap = onTap
        super.init(frame: .zero)
        setupCard()
        setupIcon()
        setupTexts(title: title, message: message)
        setupButton()
        setupLayout()
        setupAccessibility()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    var announcement: String { [title, message].compactMap { $0 }.joined(separator: ". ") }

    private func setupCard() {
        backgroundColor = Banner.theme.background
        layer.cornerRadius = Banner.theme.cornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = Banner.theme.border.cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 16
        layer.shadowOffset = CGSize(width: 0, height: 8)
    }

    private func setupIcon() {
        icon.image = UIImage(systemName: style.symbol)
        icon.tintColor = style.tint
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title3)
        icon.setContentHuggingPriority(.required, for: .horizontal)
        icon.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setupTexts(title: String, message: String?) {
        titleLabel.textColor = Banner.theme.title
        titleLabel.text = title
        messageLabel.textColor = Banner.theme.message
        messageLabel.numberOfLines = 2
        messageLabel.text = message
        messageLabel.isHidden = message == nil
        // when the expanded banner hits its height cap, the message gives way first
        messageLabel.setContentCompressionResistancePriority(.defaultHigh - 1, for: .vertical)
        readMore.isHidden = true
    }

    private func setupButton() {
        guard let action else { return button.isHidden = true }
        let font = Banner.theme.actionFont
        button.configuration?.title = action.title
        button.configuration?.baseForegroundColor = Banner.theme.accent
        button.configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer {
            var attributes = $0
            attributes.font = font
            return attributes
        }
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: Layout.touch).isActive = true
        button.addAction(UIAction { [weak self] _ in self?.onAction?() }, for: .primaryActionTriggered)
    }

    private func setupLayout() {
        let texts = UIStackView(arrangedSubviews: [titleLabel, messageLabel, readMore])
        texts.axis = .vertical
        texts.spacing = Layout.xxs / 2
        content.addArrangedSubview(icon)
        content.addArrangedSubview(texts)
        content.spacing = Layout.s
        content.alignment = .center
        let row = UIStackView(arrangedSubviews: [content, button])
        row.spacing = Layout.xs
        row.alignment = .center
        addSubviews(row)
        let inset = Layout.s
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: inset),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -inset),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Layout.m),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: action == nil ? -Layout.m : -Layout.xxs),
            row.heightAnchor.constraint(greaterThanOrEqualToConstant: Layout.touch),
        ])
    }

    // the icon and texts read as one element; the action button stays its own element next to it
    private func setupAccessibility() {
        content.isAccessibilityElement = true
        content.accessibilityLabel = announcement
        content.accessibilityHint = onTap == nil ? Banner.theme.strings.dismissHint : Banner.theme.strings.openHint
        content.accessibilityIdentifier = "banner.\(style.rawValue)"
        button.accessibilityIdentifier = "banner.action"
        readMore.accessibilityIdentifier = "banner.readMore"
        readMore.accessibilityTraits = .button
        updateAccessibilityElements()
    }

    // "Read more" sits inside the text group, so it is listed on its own to stay reachable
    func updateAccessibilityElements() {
        accessibilityElements = [content, readMore, button].filter { !$0.isHidden }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: layer.cornerRadius).cgPath
    }
}

extension BannerView {
    func pin(in root: UIView) {
        root.addSubviews(self)
        let side = 2 * Layout.m
        let fill = widthAnchor.constraint(equalTo: root.widthAnchor, constant: -side)
        // just under required: at 750 the action button's required hugging won and the card shrank to its text
        fill.priority = .required - 1
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: root.safeAreaLayoutGuide.topAnchor, constant: Layout.xs),
            centerXAnchor.constraint(equalTo: root.centerXAnchor),
            widthAnchor.constraint(lessThanOrEqualToConstant: Banner.theme.maxWidth),
            fill,
            heightAnchor.constraint(lessThanOrEqualTo: root.heightAnchor, multiplier: 0.5),
        ])
        root.layoutIfNeeded()
    }
}

/// Spacing used by banners, the sheet and notices.
enum Layout {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    static let touch: CGFloat = 44
}

/// A label that follows Dynamic Type and wraps.
final class BannerLabel: UILabel {
    init(font: UIFont, color: UIColor? = nil, text: String? = nil) {
        super.init(frame: .zero)
        self.font = font
        textColor = color ?? Banner.theme.message
        adjustsFontForContentSizeCategory = true
        numberOfLines = 0
        self.text = text
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // wrapping labels keep a stale width from the first layout pass otherwise
    override func layoutSubviews() {
        super.layoutSubviews()
        guard numberOfLines == 0, preferredMaxLayoutWidth != bounds.width else { return }
        preferredMaxLayoutWidth = bounds.width
    }
}

extension UIView {
    func addSubviews(_ views: UIView...) {
        for view in views {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
    }
}
