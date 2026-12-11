//
//  BannerView+Motion.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 04/12/2026.
//

import UIKit

// drops in and lifts out along the same path; with Reduce Motion it only fades
extension BannerView {
    private var hiddenOffset: CGFloat { -(frame.maxY + layer.shadowRadius + layer.shadowOffset.height) }

    func dropIn() {
        if Motion.reduced {
            alpha = 0
            return UIView.animate(withDuration: 0.2) { self.alpha = 1 }
        }
        transform = CGAffineTransform(translationX: 0, y: hiddenOffset)
        Motion.spring(response: 0.4) { self.transform = .identity }
    }

    /// `velocity` is the finger's speed in points per second, negative when moving up.
    func liftOut(velocity: CGFloat = 0, completion: @escaping () -> Void) {
        if Motion.reduced {
            return UIView.animate(withDuration: 0.2, animations: { self.alpha = 0 }, completion: { _ in completion() })
        }
        let distance = hiddenOffset - transform.ty
        let hidden = CGAffineTransform(translationX: 0, y: hiddenOffset)
        Motion.spring(response: 0.3, velocity: relative(velocity, distance), { self.transform = hidden }, completion: { _ in completion() })
    }

    func snapBack(velocity: CGFloat) {
        Motion.spring(response: 0.3, bounce: 0.2, velocity: relative(velocity, -transform.ty)) { self.transform = .identity }
    }

    var isExpanded: Bool { messageLabel.numberOfLines == 0 }

    /// Grows to the whole message, up to the half-screen cap; a message that still does not fit is cut and "Read more" shows.
    func expand() {
        guard !isExpanded else { return }
        // the card's height is solved in the window's root view, so that view is the one to lay out again
        let relayout = { self.superview?.setNeedsLayout(); self.superview?.layoutIfNeeded() }
        let grow = {
            self.messageLabel.numberOfLines = 0
            relayout()
            self.readMore.isHidden = !self.isMessageCut
            relayout()
        }
        if Motion.reduced { grow() } else { Motion.spring(grow) }
        updateAccessibilityElements()
    }

    private var isMessageCut: Bool {
        let fits = messageLabel.sizeThatFits(CGSize(width: messageLabel.bounds.width, height: .greatestFiniteMagnitude))
        return fits.height > messageLabel.bounds.height + 1
    }

    /// Stops a running drop or snap where it is on screen, so a drag starts from there without a jump.
    func grab() -> CGFloat {
        let offset = layer.presentation()?.affineTransform().ty ?? transform.ty
        layer.removeAllAnimations()
        transform = CGAffineTransform(translationX: 0, y: offset)
        return offset
    }

    /// Follows the finger upward 1:1 and resists downward.
    func drag(to offset: CGFloat) {
        let height = bounds.height
        let resisted = offset * height * 0.55 / (height + 0.55 * offset)
        transform = CGAffineTransform(translationX: 0, y: offset < 0 ? offset : resisted)
    }

    /// Where a flick would come to rest, so a short fast swipe still dismisses.
    static func projected(_ offset: CGFloat, velocity: CGFloat) -> CGFloat {
        offset + velocity / 1000 * 0.998 / (1 - 0.998)
    }

    private func relative(_ velocity: CGFloat, _ distance: CGFloat) -> CGFloat {
        distance == 0 ? 0 : velocity / distance
    }
}

@MainActor
enum Motion {
    static var reduced: Bool { UIAccessibility.isReduceMotionEnabled }

    static func spring(
        response: TimeInterval = 0.35,
        bounce: CGFloat = 0,
        velocity: CGFloat = 0,
        _ animations: @escaping () -> Void,
        completion: ((Bool) -> Void)? = nil
    ) {
        UIView.animate(
            springDuration: response,
            bounce: bounce,
            initialSpringVelocity: velocity,
            options: [.allowUserInteraction, .beginFromCurrentState],
            animations: animations,
            completion: completion
        )
    }

    // fades and collapses a view in or out; with reduced motion it only fades
    static func reveal(_ view: UIView, _ shown: Bool) {
        guard view.isHidden == shown else { return }
        if shown { view.alpha = 0 }
        if reduced {
            if shown { view.isHidden = false }
            return UIView.animate(withDuration: 0.2, animations: { view.alpha = shown ? 1 : 0 }, completion: { _ in view.isHidden = view.alpha == 0 })
        }
        spring {
            view.isHidden = !shown
            view.alpha = shown ? 1 : 0
            view.window?.layoutIfNeeded()
        }
    }
}
