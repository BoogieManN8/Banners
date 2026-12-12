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

## How it behaves

- Showing a banner while another is on screen puts it in a queue of up to 3. When the queue is full the oldest waiting banner is dropped. A banner whose text is already on screen or waiting is ignored.
- A tap on the banner body dismisses it and then runs `onTap`, if you gave one. The action button runs only its own handler. A long press never also counts as a tap.
- The timer pauses while a finger is on the banner. After a long press shows the whole message, the banner waits `Banner.expandedDuration` (6 seconds) once the finger lifts.
- An expanded banner grows up to half the screen. If the message still does not fit, it is cut and "Read more" opens the full text in a sheet. The sheet is presented above other sheets and overlays.
- Swiping follows the finger 1:1 upward and resists downward. A short fast flick upward is enough to dismiss.
- With VoiceOver on, a banner that has an action button stays until it is dismissed, so there is time to reach the button. The icon and texts are read as one element; the action button and "Read more" are separate elements.
- With Reduce Motion on, banners and notices fade instead of sliding.
- Banners go to the foreground active scene, then a foreground inactive one (for example at launch or with Control Center open), then any scene. This works the same with an app delegate, a scene delegate or a SwiftUI `App`. Touches outside the banner reach the app underneath.
- `Banner.retryable` returns false for every error by default, so no Retry button shows until you set it. Pass `retry:` only for calls that read data. A call that changes data on the server, such as placing an order or sending money, should not be retried from a banner.
- `BannerTheme.interfaceStyle` defaults to `.unspecified`, which follows the app.
- `Banner.topViewController()` returns the top presented screen of the window under the banners.

### Known limitation

`Notice` (SwiftUI) uses `theme.messageFont`, which is scaled once when the theme is built. Unlike `NoticeView`, its text size does not follow a Dynamic Type change made while the app is running.

## Testing

The package uses UIKit, so run the tests on an iOS simulator, not with `swift test`:

```bash
xcodebuild test -scheme Banners -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0'
```

Presenter tests use an injected container view and a manual clock, so no test waits on a real timer.
