# ClankerKit

SwiftUI components for iOS 27+. Turn a button into a sign-in sheet, keep the shutter under your thumb, take a checkout from payment to receipt, or open a bug report from a flag.

[Try the interactive examples and read the docs](https://clankerkit.dev)

| [Sign in](Example/SurfaceAuth/SignInSheet.swift) | [Quick Capture](Example/SurfaceAuth/QuickCapture.swift) | [Payment](Example/SurfaceAuth/PaymentExample.swift) | [Help flag](Example/SurfaceAuth/HelpFlag.swift) |
| :---: | :---: | :---: | :---: |
| <img src="Documentation/sign-in.gif" width="205" alt="A message button opens a numeric keypad and hands off to the home screen"> | <img src="Documentation/quick-capture.gif" width="205" alt="A camera opens above the shutter and the photo slides into a thumbnail"> | <img src="Documentation/payment.gif" width="205" alt="An upgrade button expands into checkout and then shows a receipt"> | <img src="Documentation/resolve.gif" width="205" alt="A flag opens a bug report. The form slides to a follow-up question, confirms submission, then shrinks back into the flag."> |

## Install

The package uses Swift 6.4 and has no external dependencies.

1. In Xcode, choose **File → Add Package Dependencies**.
2. Enter `https://github.com/United-States-Clanker-Company/ClankerKit.git` and select version `0.1.0`. For `Resolve`, select the `master` branch until the next release.
3. Add the **ClankerKit** library to your iOS target.

## Open a sheet from a button

Use [Surface](Sources/ClankerKit/Surface.swift) in a container that fills the screen. The label sets the button size. The sheet grows to fit its content. Call `dismiss()` to return to the button or `handoff(_:)` to pass a value to the next view.

```swift
import ClankerKit
import SwiftUI

struct Welcome: View {
    @State private var name: String?

    var body: some View {
        if let name {
            Text("Welcome, \(name)!")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
        } else {
            Surface(fill: Color(uiColor: .systemBackground), buttonFill: .indigo,
                    onHandoff: { name = $0 }) {
                Text("Sign in").foregroundStyle(.white).padding()
            } content: { actions in
                VStack(spacing: 20) {
                    Button("Continue as Sam") { actions.handoff("Sam") }
                    Button("Cancel", action: actions.dismiss)
                }
                .padding()
            }
        }
    }
}
```

## Open a centered form from a flag

Place [Resolve](Sources/ClankerKit/Resolve.swift) anywhere a button fits. Its label sets the button size. The form opens above the screen, blocks background interaction, and scrolls if it outgrows the space above the keyboard.

```swift
Resolve(fill: Color(uiColor: .systemBackground), buttonFill: .orange,
        confirmation: "Report submitted") {
    Image(systemName: "flag.fill")
        .foregroundStyle(.white)
        .frame(width: 44, height: 44)
        .accessibilityLabel("Report a bug")
} content: { actions in
    VStack(spacing: 16) {
        Button("Simulate submission", action: actions.complete)
        Button("Cancel", action: actions.dismiss)
    }
    .padding()
}
```

Call `actions.dismiss()` to return directly to the button. After success, call `actions.complete()` to show a checkmark and your confirmation message inside the full-size popover. The popover then shrinks back into the button in one motion. Keep the button in place through the animation.

For a multi-step form, switch pages inside the content closure. The [help flag example](Example/SurfaceAuth/HelpFlag.swift) slides from the report to a follow-up question. Tapping **Back** restores the draft. Either answer submits the report, and `dismissalDisabled` blocks cancellation while submission is in progress.

## Run the examples

Clone this repository, open [SurfaceAuth.xcodeproj](Example/SurfaceAuth.xcodeproj) in Xcode, and run a shared scheme.

- **SurfaceAuth** — Enter `4155550123`, then `123456`. **Resend** alternates between `654321` and `123456`. Relaunch to sign in again.
- **QuickCapture** — Tap the camera, then the shutter. Tap the thumbnail to open Quick Look. The demo saves to Photos, including sample landscapes on the simulator. Use an iPhone to try the rear camera and haptics.
- **Payment** — Choose Pro, Coins, or Apparel. Tap the purchase button. Open **…** before paying to try **Decline once** or **Delayed approval**.
- **Resolve** — Tap the orange flag on Welcome Home. Describe the issue, tap **Submit report**, then choose whether to allow follow-up by text. Try the same flag after sign-in to see the number you verified.

Sign-in, payment, and bug reporting run locally. The demos send no SMS or reports, collect no card details, and make no charges. Your app supplies authentication, payment processing, and report delivery.

To use [BackCamera](Sources/ClankerKit/BackCamera.swift), set `NSCameraUsageDescription` in your app. Add `NSPhotoLibraryAddUsageDescription` if you save shots to Photos. Previewing the captured JPEG in Quick Look requires no photo library read access.

## Tests

Run [`./Scripts/test`](Scripts/test) with Xcode 27 and an iOS 27 simulator runtime installed. It creates a temporary iPhone simulator, grants the example permission to add photos, runs the package, example, and UI tests, then removes that simulator.

## License

[MIT](LICENSE)
