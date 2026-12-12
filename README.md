# BotAnimations

[![CI](https://github.com/KlementXV/BotAnimations/actions/workflows/ci.yml/badge.svg)](https://github.com/KlementXV/BotAnimations/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Swift 6](https://img.shields.io/badge/Swift-6-orange.svg)
![iOS 17+ | macOS 14+](https://img.shields.io/badge/platforms-iOS%2017%2B%20%7C%20macOS%2014%2B-lightgrey.svg)

BotAnimations is a SwiftUI package for adding animated mascots to an iOS 17+ or macOS 14+ app. Shapes and expressions are drawn at runtime, with no external dependencies.

![Built-in mascots](docs/images/mascots.png)

## Try the demo

Open `Demo/BotAnimationsDemo.xcodeproj` in Xcode, choose the `BotAnimationsDemo` scheme, and run it on **My Mac** or an iOS simulator. The demo app, Bot Studio, is in French. Its **Mouvement** (Motion), **Style** and **Yeux** (Eyes) tabs let you combine settings and see the result on the mascot. **Copier le code** (Copy code) exports a SwiftUI view with the selected style, motion and expression.

<p align="center">
  <img src="docs/images/studio-orbit.png" width="280" alt="Bot Studio with the Orbit mascot">
  &nbsp;&nbsp;
  <img src="docs/images/studio-ghost.png" width="280" alt="Bot Studio Style tab with the Ghost mascot and its sheet motion slider">
</p>

## Add the package

In your Xcode project, choose **File → Add Package Dependencies**, paste `https://github.com/KlementXV/BotAnimations`, then add the `BotAnimations` product to your app target. The package uses Swift 6.

With Swift Package Manager, add the dependency to `Package.swift`:

```swift
.package(url: "https://github.com/KlementXV/BotAnimations", from: "1.0.0")
```

Use `branch: "main"` instead to follow the latest changes before the next release.

```swift
import BotAnimations
import SwiftUI

struct AssistantMascot: View {
    let isSpeaking: Bool
    let speechLevel: Double  // From 0 to 1

    var body: some View {
        BotView(
            style: .orbit,
            state: isSpeaking ? .speaking : .listening,
            gaze: BotGaze(x: 0.35, y: -0.15),
            intensity: speechLevel
        )
        .frame(width: 160, height: 160)
        .accessibilityLabel("Assistant")
    }
}
```

| State | Motion |
| --- | --- |
| `.idle` | Breathing and blinking |
| `.listening` | Attentive tilt with open eyes |
| `.thinking` | Gaze searching upward and to the sides |
| `.speaking` | Body pulses driven by `intensity` |
| `.reading` | Lowered gaze that sweeps each line from left to right, then returns to the next line |
| `.happy` | Cheerful bounce |
| `.sad` | Slumped body, lowered gaze and long sighs |
| `.surprised` | A startle on entering the state, then a stretched body and wide-open eyes |
| `.resting` | Closed eyes and slow breathing |
| `.loading` | The mascot shrinks into a dot between three animated dots |

![The Orbit mascot in each state](docs/images/states.png)

`BotGaze` takes axes from `-1` to `1`. Positive values point right and down. An explicit target overrides the spontaneous gaze, including `.center`. Pass `nil` when tracking ends to return to the current state's gaze. Your app drives `state`, `gaze` and `intensity` from its own events or audio levels. `BotView` interpolates changes of state, expression and gaze. Still poses are available with `isAnimated: false`, and are used automatically when the system **Reduce Motion** setting is on.

## Adjust idle motion

`idleMotion` is a `Double` from `0.0` to `1.0`. At `0.0`, spontaneous breathing, tilting and gaze stop in the `.idle` and `.resting` states. `0.5` is the default, and `1.0` exaggerates these movements. In Bot Studio, the **Mouvement → Mobilité au repos** slider lets you try values in between.

```swift
BotView(style: .orbit, state: .idle, idleMotion: 0.25)
```

At `0.0`, your app can still direct the gaze and trigger one-shot gestures. The system **Reduce Motion** setting takes precedence over idle motion.

## Adjust blink speed

`blinkSpeed` sets the speed of automatic blinks, independently of `idleMotion`. `0.0` turns them off, `1.0` is the default rhythm, and `2.0` blinks twice as fast. The **Yeux → Vitesse du clignement** slider accepts any value in between.

```swift
BotView(style: .orbit, state: .idle, idleMotion: 0, blinkSpeed: 0.75)
```

## Freeze the mascot

`isFrozen` keeps the last displayed pose, including the eyes, gaze and loading dots, and stops the `TimelineView` that supplies animation frames. With `isFrozen: true` from the start, the mascot begins in a still pose. When freezing is turned off, the mascot catches up with the current settings and state. One-shot gestures play once the mascot is active.

```swift
BotView(style: .orbit, state: .loading, isFrozen: isSavingEnergy)
```

In Bot Studio, this setting is under **Mouvement → Mode figé**.

## Show loading

Pass `.loading` while waiting, then return to the state you want. The mascot hops and spins in place to the right. It turns to its profile, then its back, before facing front again and landing as the center dot. The dots take on its color or gradient. The view keeps its frame during the transition. With **Reduce Motion**, the three dots stay still.

When loading ends, the dots merge. The silhouette re-forms with a slight turn to the right, and the eyes open as the mascot faces front again.

```swift
struct RequestMascot: View {
    let isLoading: Bool

    var body: some View {
        BotView(style: .orbit, state: isLoading ? .loading : .idle)
            .frame(width: 120, height: 120)
    }
}
```

## Trigger a body gesture

The available body gestures are the jump in place (`.jump`), the spinning jump (`.spinningJump`), the forward flip (`.salto`), the double-spin jump (`.doubleSpin`), the nod (`.nod`), the head shake (`.shakeHead`), the greeting (`.greet`) and the celebration (`.celebrate`). Bot Studio lists them in its **Mouvement** tab.

![The forward flip, frame by frame](docs/images/salto.png)

In your app, create a new `BotBodyAction` each time you trigger one. The gesture plays once, then the mascot resumes its current motion. Gestures are paused during loading and while **Reduce Motion** is on.

```swift
struct JumpingMascot: View {
    @State private var bodyAction: BotBodyAction?

    var body: some View {
        VStack {
            BotView(style: .orbit, state: .listening, bodyAction: bodyAction)
                .frame(width: 160, height: 160)

            Button("Jump") { bodyAction = BotBodyAction(.jump) }
            Button("Forward flip") { bodyAction = BotBodyAction(.salto) }
        }
    }
}
```

In Bot Studio, select a body or eye gesture to inspect it on a still pose. The preview can play it in slow motion, pause it, or scrub to any moment with the slider. In SwiftUI, `animationPreview: BotAnimationPreview(elapsed: 0.25)` shows a gesture passed to `BotView` a quarter of a second in. Its `duration` property gives its length in seconds.

## Draw a mascot

Use one of the built-in styles (`.orbit`, `.pebble`, `.spark`, `.droplet`) or create your own. The body accepts a solid color or a linear gradient with an angle in degrees. A `0°` gradient runs from left to right and a `90°` gradient from top to bottom.

The **Dome** (`.dome`), **Double dome** (`.doubleDome`), **Bean** (`.bean`) and **Rosette** (`.rosette`) models are available in the Bot Studio gallery and in `BotStyle`. Their outlines can also be used on their own through `BotSilhouette`. Both domes reuse the arch motif of [Murmur's Buddies](https://github.com/getumbrel/murmur/blob/master/docs/DESIGN.md#buddy).

The **Ghost** model (`.ghost`) is offered in the same places. Its sheet flutters on its own: the hem ripples, shivers and sways while the head stays still. Use `.ghost(sheetMotion:)` to choose how much it moves, from `0` (still) to `2` (twice the default). `.ghost` is the same as `sheetMotion: 1`.

```swift
BotStyle(silhouette: .ghost(sheetMotion: 1.5), bodyFill: .solid(.mint))
```

**Beacon** (`.beacon`), **Sprout** (`.sprout`) and **Tuft** (`.tuft`) form a family inspired by Murmur's Buddies. They share an arched body, two small feet, capsule eyes and soft lighting. Bot Studio shows them under **Mascottes inspirées de Murmur**.

The built-in silhouettes also include `.heart`, `.cloud`, `.roundedRectangle(cornerRadius:)` and `.polygon(sides:rounding:)`. The rectangle's radius ranges from `0` to `0.5` of its shorter side, and the polygon accepts 3 to 16 sides. The superellipse (`.superellipse(exponent:)`) goes from an oval to a soft square as its exponent goes from 2 to 8. The star (`.star(points:innerRadius:)`) accepts 3 to 12 points and an inner radius from `0.4` to `0.85` of the outer radius. For a freeform shape, pass a `BotSilhouette { rect in … }` closure that returns a `Path` inside the given rectangle.

Eyes can be capsules, circles, ovals, rounded squares or diamonds. Their spacing, size and vertical offset are fractions of the body size. When you omit `eyeVerticalOffset`, the style uses the height the silhouette recommends. Placement adjusts to keep both eyes together inside the outline when the gaze or their size brings them close to its edge. Bot Studio lets you adjust their width, height and vertical position.

To give a mascot wings, add `wings: .feathered` or `wings: .butterfly` to any silhouette. Bot Studio lets you choose the wing type, size and hinge point. When their color is omitted, wings use the body fill. They fold away during the transition to the loading dots.

```swift
import BotAnimations
import SwiftUI

let customStyle = BotStyle(
    silhouette: .polygon(sides: 6, rounding: 0.25),
    bodyFill: .linearGradient(start: .pink, end: .purple, angle: 45),
    eyeColor: .white,
    eyeSpacing: 0.25,
    eyeWidth: 0.13,
    eyeHeight: 0.20,
    eyeShape: .oval
)
```

Existing code that uses `bodyColor` still works. Assigning `style.bodyColor` applies a solid color. Use `style.bodyFill` to change the gradient.

## Animate the eyes

The `expression` parameter combines any body motion with a neutral, happy, surprised, skeptical, focused, sleepy or sad look. `.automatic` uses the expression that goes with the motion.

For a one-shot gesture, pass a `BotEyeAction`. Create a new action each time to replay the same gesture. The available gestures are a single or double blink, a wink on either side (as seen from the front), a wandering look and an eye roll. A new gesture starts from the visible pose. The eyes then return to the current expression and gaze.

```swift
struct ThinkingMascot: View {
    @State private var eyeAction: BotEyeAction?

    var body: some View {
        VStack {
            BotView(
                style: customStyle,
                state: .thinking,
                expression: .skeptical,
                eyeAction: eyeAction
            )
            .frame(width: 160, height: 160)

            Button("Wink left") {
                eyeAction = BotEyeAction(.winkLeft)
            }
        }
    }
}
```

Expressions stay visible with **Reduce Motion**. One-shot gestures are paused while that setting is on or when `isAnimated` is `false`.

## Development

Run the engine tests from the package root:

```bash
swift test
```

The demo is in `Demo/BotAnimationsDemo.xcodeproj` and uses the local package. Continuous integration runs the tests and builds the demo for the iOS simulator on every push and pull request.

### Releases

Push a version tag to publish a release:

```bash
git tag v1.0.0
git push origin v1.0.0
```

The release workflow runs the tests, then creates a GitHub release for the tag with notes generated from the merged changes. Tags with a suffix, such as `v1.1.0-beta.1`, are published as prereleases. Swift Package Manager resolves versions from these tags.

## Credits

The Beacon, Sprout and Tuft mascots and the arched models are inspired by [Murmur's Buddies](https://github.com/getumbrel/murmur/blob/master/docs/DESIGN.md#buddy) (MIT License).

## License

BotAnimations is released under the MIT License. See [LICENSE](LICENSE).
