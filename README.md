# Banners

In-app message banners and inline notices for UIKit and SwiftUI apps. A banner drops in from the top above every screen and sheet, waits a few seconds and lifts out. It can carry an action button, opens a long message in a sheet, and can be swiped away, held or long-pressed to read the whole text.

## Features

- **One call from anywhere on the main actor**: `Banner.show(.success, title: "Signed in")`, `Banner.show(error)`.
- **Queue, not pile-up**: one banner on screen; the rest wait in a queue of 3 (newest kept), duplicates dropped.
- **Gestures**: swipe up to dismiss, hold to pause the timer, long-press to expand, tap to dismiss (or run `onTap`, or open the full text in a sheet when it is cut).
- **Accessible**: VoiceOver announcement, the action button is its own element, Dynamic Type, Reduce Motion fades instead of sliding.
- **Themeable**: colors, fonts, sizes and words in one `BannerTheme`; the app's error words through a hook.
- **SwiftUI too**: the same calls work in a SwiftUI `App`, plus `.bannerError($error)` and a `Notice` view.
- **Zero Dependencies**: UIKit and SwiftUI only.

Requirements: iOS 17 (uses spring animations and trait overrides from iOS 17). Swift tools 6.0, Swift 6 language mode; the public API is `@MainActor`.

## Usage

### 1. Theme and hooks, once at launch

Set these before the first banner or notice is built (for example in `application(_:didFinishLaunchingWithOptions:)`). Defaults are system colors and English words.

```swift
import Banners

var theme = BannerTheme()
theme.success = .systemGreen
theme.accent = .systemYellow
theme.interfaceStyle = .dark
Banner.theme = theme

// your own error types to banner words; nil falls back to "Something went wrong" + localizedDescription
Banner.errorContent = { error in
    (error as? URLError).map { _ in Banner.Content(style: .error, title: "No connection", message: nil) }
}
// errors a second try may fix; only these get a Retry button
Banner.retryable = { $0 is URLError }
```

### 2. Show banners

```swift
Banner.success("Signed in")
Banner.error("Sign-in failed", message: "Wrong email or password.")

Banner.show(.warning, title: "Price moved", message: "BTC/USDT changed more than 2%.")
Banner.show(.info, title: "Order filled", message: "Tap to see your orders") { openOrders() }
Banner.show(.error, title: "Order failed", action: .init(title: "Retry") { retry() })

Banner.show(error)                         // words from errorContent
Banner.show(error, title: "Not saved")     // own title, message from errorContent
Banner.show(error, retry: { reload() })    // Retry button only if retryable(error); read calls only

Banner.copy(address, title: "Address copied", expiresAfter: 120)
Banner.favorite(added: true) { undo() }
Banner.dismiss()                           // clears the queue too
```

### 3. Inline notices

```swift
let notice = NoticeView(style: .warning)   // .plain, .info, .warning, .error
notice.text = "Send only USDT on TRON."     // fades in; nil fades out
```

### 4. SwiftUI

The same calls work in a pure SwiftUI app (`@main struct MyApp: App`, no app or scene delegate). Banners go to the foreground active window scene in a window of their own, above sheets and full screen covers. Set the theme and hooks in the `App` initializer:

```swift
import Banners
import SwiftUI

@main
struct MyApp: App {
    init() {
        var theme = BannerTheme()
        theme.success = .systemMint            // still UIKit colors and fonts
        Banner.theme = theme
        Banner.retryable = { $0 is URLError }
    }

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
```

Call banners from button actions, `.task` and async code on the main actor:

```swift
Button("Copy") { Banner.copy(address, title: "Address copied") }

.task {
    do { try await load() } catch { Banner.show(error, retry: { reload() }) }
}
```

`.bannerError($error)` shows an optional error as a banner when it becomes non-nil, then sets it back to nil. It takes any `Error` type and the same `title` and `retry` as `Banner.show(_ error:)`:

```swift
@State private var error: LoadError?

var body: some View {
    List(items) { ... }
        .task { do { items = try await load() } catch { self.error = error as? LoadError } }
        .bannerError($error, retry: { reload() })
}
```

`Notice` is the SwiftUI version of `NoticeView`, with the same styles, theme colors and font. It shows nothing while the text is nil and fades on change:

```swift
Notice(isTron ? nil : "Send only USDT on TRON.", style: .warning)
```

### UI tests

Set `Banner.sticky = true` and banners stay until tapped or swiped. Accessibility identifiers: `banner.error|success|warning|info` (the card), `banner.action`, `banner.readMore`, `banner.sheet`, `banner.sheet.text`.

## Migrating from the in-app copy

The package is a move of SforTrade's `SforTrade/Components/Views/Banner*.swift` and `NoticeView.swift`. Behaviour, timings, gestures, layout and accessibility identifiers are unchanged. The design tokens, the app's error types and the UI-test launch flag moved out to the app's launch code.

### Symbol mapping

| In-app (old) | Package (new) |
|---|---|
| `Banner.show(_:title:message:action:onTap:)` | same |
| `Banner.show(_ error:title:retry:)` | same (Retry button now needs `Banner.retryable`) |
| `Banner.dismiss()`, `Banner.favorite(added:undo:)`, `Banner.topViewController()` | same |
| `Banner.copy(_:title: String = "Copied", expiresAfter:)` | `Banner.copy(_:title: String? = nil, expiresAfter:)`, call sites unchanged |
| `Banner.Style` (`duration`, `symbol`, `tint`, `haptic`, `allCases`, `rawValue`) | same; `tint` reads `Banner.theme` |
| `Banner.Action(title:handler:)` | same |
| `Banner.Content`, `Banner.content(for:)` | same; app cases go in `Banner.errorContent` |
| `Banner.isRetryable(_:)` | same; app rules go in `Banner.retryable` |
| `Banner.expandedDuration` | same |
| `NoticeView(style:)`, `.style`, `.text`, `NoticeView.Style` (`symbol`, `color`, `textColor`) | same; colors read `Banner.theme` |
| `BannerPresenter`, `BannerView`, `BannerMessageSheet`, `BannerView+Motion` | internal to the package, no app use |
| `ProcessInfo...contains("UI_TESTING_STICKY_BANNERS")` inside the presenter | `Banner.sticky`, set by the app |
| `Theme.Haptics.commit()` on long-press | inlined (`UIImpactFeedbackGenerator(style: .medium)`) |
| `Theme.Motion.spring/reveal`, `TextLabel`, `addSubviews`, `withPriority` | package-internal copies |
| `Theme.Color.down/up/gold/textSecondary` (banner tints) | `theme.error/success/warning/info` |
| `Theme.Color.overlay`, `.border`, `.textPrimary`, `.textSecondary` | `theme.background`, `.border`, `.title`, `.message` |
| `Theme.Color.gold` (action button, "Read more") | `theme.accent` |
| `Theme.Color.info/warning/error` (notice) | `theme.noticeInfo/noticeWarning/noticeError` |
| `TextStyle.label/caption/link/body` fonts, sheet title 22 bold | `theme.titleFont/messageFont/actionFont/sheetBodyFont`, `theme.sheetTitleFont` |
| `Theme.Radius.medium/large`, `Theme.Size.cardMaxWidth` | `theme.cornerRadius/sheetCornerRadius/maxWidth` |
| `Theme.Spacing.*`, `Theme.Size.touch` | fixed in the package, same values (4, 8, 12, 16, 24, 32, 44) |
| banner window `overrideUserInterfaceStyle = .dark` | `theme.interfaceStyle = .dark` |
| `"Read more"`, `"Retry"`, `"Undo"`, `"Copied"`, favorites titles, `"Something went wrong"`, VoiceOver hints | `theme.strings.*`, same English defaults |

### App launch block (same look and words as before)

Paste into the app, call `Banner.configure()` at launch before any view is built. Inside `extension Banner`, `Theme`, `TextStyle`, `APIError` and `AuthError` are the Sfor app's own types: swap in yours. Keep the retry rule in its own small function, as shown. Inline in `configure()` the body gets too long and SwiftLint `function_body_length` fails.

```swift
import Banners
import UIKit

extension Banner {
    static func configure() {
        var theme = BannerTheme()
        theme.error = Theme.Color.down
        theme.success = Theme.Color.up
        theme.warning = Theme.Color.gold
        theme.info = Theme.Color.textSecondary
        theme.background = Theme.Color.overlay
        theme.border = Theme.Color.border
        theme.title = Theme.Color.textPrimary
        theme.message = Theme.Color.textSecondary
        theme.accent = Theme.Color.gold
        theme.noticeInfo = Theme.Color.info
        theme.noticeWarning = Theme.Color.warning
        theme.noticeError = Theme.Color.error
        theme.titleFont = TextStyle.label.font
        theme.messageFont = TextStyle.caption.font
        theme.actionFont = TextStyle.link.font
        theme.sheetBodyFont = TextStyle.body.font
        theme.cornerRadius = Theme.Radius.medium
        theme.sheetCornerRadius = Theme.Radius.large
        theme.maxWidth = Theme.Size.cardMaxWidth
        theme.interfaceStyle = .dark
        Banner.theme = theme
        Banner.sticky = ProcessInfo.processInfo.arguments.contains("UI_TESTING_STICKY_BANNERS")
        Banner.errorContent = appContent(for:)
        Banner.retryable = appRetryable(_:)
    }

    private static func appRetryable(_ error: Error) -> Bool {
        switch error {
        case APIError.network, AuthError.network: true
        case APIError.server(let status, _): status >= 500
        default: false
        }
    }

    private static func appContent(for error: Error) -> Content? {
        switch error {
        case let error as APIError: content(for: error)
        case let error as AuthError: content(for: error)
        default: nil
        }
    }

    private static func content(for error: APIError) -> Content {
        switch error {
        case .network: Content(style: .error, title: "No connection", message: error.errorDescription)
        case .server(let status, _) where status >= 500: Content(style: .error, title: "Server error", message: "Sfor is not answering right now. Try again.")
        case .rateLimited: Content(style: .warning, title: "Too many requests", message: "Try again in a moment.")
        case .accessDenied, .server, .decoding: Content(style: .error, title: "Something went wrong", message: error.errorDescription)
        }
    }

    private static func content(for error: AuthError) -> Content {
        switch error {
        case .sessionExpired: Content(style: .warning, title: "Session expired", message: "Sign in again.")
        case .tooManyAttempts: Content(style: .warning, title: "Too many attempts", message: "Wait a few minutes and try again.")
        case .network: content(for: APIError.network)
        default: Content(style: .error, title: "Something went wrong", message: error.errorDescription)
        }
    }
}
```

### App-side checklist

- Add the package by exact version `1.0.0` and link `Banners` to the app target only, like `Networking`. Test files just `import Banners`; linking it into the hosted test bundle too would give a second copy of `Banner.theme` and the hooks.
- Delete `Components/Views/Banner.swift`, `Banner+Events.swift`, `BannerPresenter.swift`, `BannerView.swift`, `BannerMessageSheet.swift`, `NoticeView.swift` and `Components/Animations/BannerView+Motion.swift`.
- Keep `Components/Views/BannerPreview.swift` (DEBUG `-spike banners`) in the app: it uses the app's `SecondaryButton` and `Theme`, and only the public API. Add `import Banners`.
- Add `import Banners` to every file that uses `Banner` or `NoticeView`, tests included. Find them with `grep -rlE 'Banner\.|NoticeView' --include=*.swift <app and test folders>` and check the list against the build, not by memory. Sfor's list, as an example: Home/HomeRouter, Deposit/DepositRouter, Deposit/Components/DepositTicketView, Deposit/Components/DepositWatchView, TradeSpike/TradeViewController+More, TradeChartViewController, TradeConfirmViewController, TradeViewController+Banners, TradeAccountPanel, Auth/Unlock/UnlockRouter, Auth/Spike/AuthSheetFlow+Actions, Transfer/TransferViewController, Profile/ProfileRouter, Markets/MarketList/MarketListViewController+Collection, Wallet/WalletRouter, Orders/OrdersRouter, Withdraw/WithdrawViewController, Main/MainTabRouter+Access, Analytics/AnalyticsViewController, WalletHistory/WalletHistoryRouter, Components/Cells/NetworkCard, NetworkCardCell, Components/Views/ReceiptCardView, TotpStepView, AddressChunkLabel, WithdrawPresenter+State, WithdrawPresenter+Send, WithdrawPresenterTests, TwoFactor/TwoFactorSetupRouter.
- Retry call sites: change `Banner.show(error, retry: retry)` to `Banner.show(error, retry: { retry() })`. The package's retry closure is `@MainActor`, and passing a non-isolated function value gives a Sendable warning.
- Call `Banner.configure()` in `AppDelegate` before the unit-test early return. Hosted tests read `Banner.theme`, so it must be set even when the app skips the rest of its launch.
- Tests: `SforTradeTests/BannerTests.swift` is superseded by this package's tests, delete it. `BannerEventsTests.swift` stays (it tests the app's mapping in the launch block and the order summary). `WalletKitTests`, `WalletKitShots`, `WalletKitCardShots`, `TradeConfirmTests`, `OrdersPresenterFlowTests` need `import Banners`. They read `Banner.theme`, so `Banner.configure()` must have run (the hosted app's launch does it).
- UI tests are unchanged: same identifiers, same `UI_TESTING_STICKY_BANNERS` launch argument.

## Testing

The package uses UIKit, so run the tests on an iOS simulator, not with `swift test`:

```bash
xcodebuild test -scheme Banners -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0'
```

Presenter tests use an injected container view and a manual clock, so no test waits on a real timer.
