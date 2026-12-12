//
//  BannerPresenter.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 04/12/2026.
//

import UIKit

/// One banner on screen at a time. A banner shown meanwhile waits in a queue of at most `queueLimit` (newest kept),
/// unless the same text is already on screen or waiting.
@MainActor
final class BannerPresenter: NSObject, UIGestureRecognizerDelegate {
    static let shared = BannerPresenter()
    static let queueLimit = 3

    /// Runs `work` after a delay and returns a cancel; tests pass a manual clock.
    typealias Schedule = @MainActor (TimeInterval, @escaping @MainActor () -> Void) -> () -> Void

    private var window: UIWindow?
    private(set) var current: BannerView?
    private(set) var queue: [BannerView] = []
    private var cancelTimer: (() -> Void)?
    private let container: (() -> UIView?)?
    private let schedule: Schedule

    /// `container` is where banners are pinned; nil means a window of their own above the app.
    init(container: (() -> UIView?)? = nil, schedule: @escaping Schedule = BannerPresenter.afterDelay) {
        self.container = container
        self.schedule = schedule
    }

    static func afterDelay(_ delay: TimeInterval, _ work: @escaping @MainActor () -> Void) -> () -> Void {
        let task = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            if !Task.isCancelled { work() }
        }
        return task.cancel
    }

    func show(_ banner: BannerView) {
        guard current == nil else { return enqueue(banner) }
        guard let root = container?() ?? (window ?? makeWindow())?.rootViewController?.view else { return }
        current = banner
        banner.onAction = { [weak self, weak banner] in self?.finish(banner, then: banner?.action?.handler) }
        banner.pin(in: root)
        addGestures(to: banner)
        banner.dropIn()
        if let haptic = banner.style.haptic { UINotificationFeedbackGenerator().notificationOccurred(haptic) }
        UIAccessibility.post(notification: .announcement, argument: banner.announcement)
        scheduleDismiss()
    }

    func dismiss() {
        queue.removeAll()
        current.map { remove($0) }
    }

    private func enqueue(_ banner: BannerView) {
        guard !([current] + queue).contains(where: { $0?.announcement == banner.announcement }) else { return }
        queue = Array((queue + [banner]).suffix(Self.queueLimit))
    }

    func remove(_ banner: BannerView, velocity: CGFloat = 0) {
        guard banner === current else { return }
        current = nil
        cancelTimer?()
        banner.isUserInteractionEnabled = false
        banner.liftOut(velocity: velocity) { [weak self] in
            banner.removeFromSuperview()
            guard let self, current == nil else { return }
            guard queue.isEmpty else { return show(queue.removeFirst()) }
            window?.isHidden = true
            window = nil
        }
    }

    // dismiss first, so a handler that shows the next banner is not dismissed with this one
    func finish(_ banner: BannerView?, then handler: (@MainActor () -> Void)?) {
        guard let banner else { return }
        remove(banner)
        handler?()
    }

    func scheduleDismiss() {
        cancelTimer?()
        cancelTimer = nil
        guard let banner = current, !Banner.sticky else { return }
        // VoiceOver users need time to reach the action button
        if banner.action != nil, UIAccessibility.isVoiceOverRunning { return }
        cancelTimer = schedule(banner.isExpanded ? Banner.expandedDuration : banner.style.duration) { [weak self, weak banner] in
            guard let self, let banner else { return }
            remove(banner)
        }
    }

    private func makeWindow() -> UIWindow? {
        guard let scene = Self.activeScene() else { return nil }
        let window = PassthroughWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        window.overrideUserInterfaceStyle = Banner.theme.interfaceStyle
        window.rootViewController = UIViewController()
        window.rootViewController?.view.backgroundColor = .clear
        window.isHidden = false
        self.window = window
        return window
    }

    /// The scene banners go to; works the same with an app or scene delegate and with a SwiftUI `App`.
    static func activeScene() -> UIWindowScene? {
        preferred(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }, state: \.activationState)
    }

    /// Foreground active first, then foreground inactive (launch, Control Center pulled down), then any.
    static func preferred<T>(_ items: [T], state: (T) -> UIScene.ActivationState) -> T? {
        let order: [UIScene.ActivationState] = [.foregroundActive, .foregroundInactive]
        return order.compactMap { wanted in items.first { state($0) == wanted } }.first ?? items.first
    }

    private func addGestures(to banner: BannerView) {
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(hold(_:)))
        hold.minimumPressDuration = 0
        hold.allowableMovement = .greatestFiniteMagnitude
        hold.cancelsTouchesInView = false
        let expand = UILongPressGestureRecognizer(target: self, action: #selector(expand(_:)))
        let tap = UITapGestureRecognizer(target: self, action: #selector(tap(_:)))
        let pan = UIPanGestureRecognizer(target: self, action: #selector(pan(_:)))
        // a long press must not also count as a tap when the finger lifts
        tap.require(toFail: expand)
        for recognizer in [hold, expand, tap, pan] {
            recognizer.delegate = self
            banner.addGestureRecognizer(recognizer)
        }
    }

    // the timer waits while a finger is on the banner
    @objc private func hold(_ recognizer: UILongPressGestureRecognizer) {
        guard recognizer.view === current else { return }
        switch recognizer.state {
        case .began: cancelTimer?()
        case .ended, .cancelled, .failed: scheduleDismiss()
        default: break
        }
    }

    // the timer is already paused by `hold`; it restarts with the longer delay on release
    @objc private func expand(_ recognizer: UILongPressGestureRecognizer) {
        guard recognizer.state == .began, let banner = recognizer.view as? BannerView, banner === current else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        banner.expand()
    }

    @objc private func tap(_ recognizer: UITapGestureRecognizer) {
        guard let banner = recognizer.view as? BannerView else { return }
        tapped(banner)
    }

    // a cut message opens in full in a sheet; otherwise tap dismisses and runs onTap
    func tapped(_ banner: BannerView) {
        guard !banner.readMore.isHidden, let message = banner.message else { return finish(banner, then: banner.onTap) }
        finish(banner) { BannerMessageSheet.present(title: banner.title, message: message) }
    }

    @objc private func pan(_ recognizer: UIPanGestureRecognizer) {
        guard let banner = recognizer.view as? BannerView, banner === current else { return }
        switch recognizer.state {
        case .began: recognizer.setTranslation(CGPoint(x: 0, y: banner.grab()), in: banner.superview)
        case .changed: banner.drag(to: recognizer.translation(in: banner.superview).y)
        case .ended, .cancelled:
            let velocity = recognizer.velocity(in: banner.superview).y
            let offset = banner.transform.ty
            guard BannerView.projected(offset, velocity: velocity) < -banner.bounds.height / 2 else { return banner.snapBack(velocity: velocity) }
            remove(banner, velocity: velocity)
        default: break
        }
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(touch.view is UIControl)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        true
    }
}

// touches outside the banner reach the app underneath
private final class PassthroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return hit === self || hit === rootViewController?.view ? nil : hit
    }
}
