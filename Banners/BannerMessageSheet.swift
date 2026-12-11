//
//  BannerMessageSheet.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 04/12/2026.
//

import UIKit

/// The full text of a banner message that was too long for the banner.
final class BannerMessageSheet: UIViewController {
    private let titleLabel: BannerLabel
    private let textView = UITextView()

    init(title: String, message: String) {
        titleLabel = BannerLabel(font: Banner.theme.sheetTitleFont, color: Banner.theme.title, text: title)
        super.init(nibName: nil, bundle: nil)
        textView.text = message
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Presents over the top window under the banners, so it shows above sheets and debug overlays too.
    static func present(title: String, message: String) {
        Banner.topViewController()?.present(BannerMessageSheet(title: title, message: message), animated: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Banner.theme.background
        view.accessibilityIdentifier = "banner.sheet"
        titleLabel.accessibilityTraits.insert(.header)
        setupText()
        setupLayout()
        setupSheet()
    }

    // the one place long text scrolls: a read-only text view, not a bare scroll view
    private func setupText() {
        textView.isEditable = false
        textView.isScrollEnabled = true
        textView.backgroundColor = .clear
        textView.font = Banner.theme.sheetBodyFont
        textView.adjustsFontForContentSizeCategory = true
        textView.textColor = Banner.theme.message
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.accessibilityIdentifier = "banner.sheet.text"
    }

    private func setupLayout() {
        view.addSubviews(titleLabel, textView)
        let safe = view.safeAreaLayoutGuide
        let side = Layout.xl
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: safe.topAnchor, constant: Layout.xxl),
            titleLabel.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: side),
            titleLabel.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -side),
            textView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: Layout.m),
            textView.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            textView.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            textView.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -Layout.m),
        ])
    }

    private func setupSheet() {
        sheetPresentationController?.detents = [.medium(), .large()]
        sheetPresentationController?.prefersGrabberVisible = true
        sheetPresentationController?.preferredCornerRadius = Banner.theme.sheetCornerRadius
    }
}
