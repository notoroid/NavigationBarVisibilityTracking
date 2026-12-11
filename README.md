# NavigationBarVisibilityTracking

Sample code that tracks the NavigationBar minimization introduced in iOS 27 (`navigationBarMinimization`)
and keeps a view placed behind the bar in sync with the bar's height and visibility.

As the NavigationBar hides and reappears in response to scrolling,
a decorative view behind the bar (a solid color view in this sample) fades out and fades in accordingly.

## Overview

In iOS 27, `UINavigationItem.navigationBarMinimization` lets the NavigationBar slide up and hide when the user scrolls down.
However, there is no API that directly reports how much of the bar is currently visible.

This sample provides the following features as an extension of `UIViewController`:

- Places a view (`NavigationBarBackgroundView`) behind the NavigationBar
- Keeps the view's height in sync with the bar's position and height using Auto Layout
- Calculates how much of the bar is visible (0 to 1) and applies it to the view's `alpha`
- Trims the left or right edge of the view where it overlaps a reserved region (`UIView.ReservedRegion`), with animation
- Restores the trimmed area when another screen is pushed
- Lets you enable or disable the reserved region adjustment, skip it in specific situations (for example, iPhone Duo unfolded in portrait), and allow a certain amount of overhang

## Screenshots

| iPhone Duo (folded) | iPhone Duo (unfolded, portrait) | iPhone Duo (unfolded, landscape) |
| --- | --- | --- |
|  <img width="2034" height="1398" alt="iPhoneDuo-Folded" src="https://github.com/user-attachments/assets/2abc3c5d-ea17-486f-bd51-3e4e627d2fd7" />  | <img width="2007" height="2853" alt="iPhoneDuo-Unfolded-Portrait" src="https://github.com/user-attachments/assets/4e3cf0fb-9595-4812-b3df-de90f965f1bf" /> | <img width="2853" height="2007" alt="iPhoneDuo-Unfolded-Landscape" src="https://github.com/user-attachments/assets/9c64df89-af54-49e6-b07b-91648dcaeb88" /> |

- **Folded**: The background view is trimmed on the left where it overlaps a reserved region.
- **Unfolded, portrait**: `CustomColorListViewController` specifies `disabledConditions: [.unfoldedPortrait]`, so the background view keeps the full width under the side status area.
- **Unfolded, landscape**: The background view is trimmed on the right so it doesn't overlap the side status area.

## Requirements

| Item | Version |
| --- | --- |
| iOS Deployment Target | 27.2 or later |
| Xcode | A version that supports the iOS 27 SDK |
| Language | Swift |
| UI Framework | UIKit (Storyboard + code) |

## Project Structure

The library code and the demo code are kept in separate folders under `NavigationBarVisibilityTracking/`.
The `NavigationBarBackground/` folder is intended to become a Swift package later.

| Path | Description |
| --- | --- |
| `NavigationBarBackground/NavigationBarBackgroundView.swift` | The core of this sample. The background view, its options, and the `UIViewController` extension that installs the view and updates its alpha |
| `NavigationBarBackground/UIView+BottomGradientShadow.swift` | A gradient shadow along the bottom edge of the background view that follows its width and alpha |
| `Demos/CustomColor/CustomColorListViewController.swift` | **Custom Color** tab. A list screen using `UITableView`. Shows how to configure minimization, reserved region options, and use the background view with a color specified in code |
| `Demos/CustomColor/CustomColorDetailViewController.swift` | The destination screen of the Custom Color tab. Shows how to use the background view on a storyboard-based screen |
| `Demos/InheritedAppearance/InheritedAppearanceListViewController.swift` | **Appearance** tab. Applies the `backgroundColor` of `navigationBar.scrollEdgeAppearance` to the background view only and adds a bottom shadow |
| `Demos/InheritedAppearance/InheritedAppearanceDetailViewController.swift` | The destination screen of the Appearance tab. Inherits the color set by the list screen |
| `Demos/Shared/UIView+LayerShadow.swift` | A helper that sets a layer shadow (not used by the demos) |
| `App/` | `AppDelegate` and `SceneDelegate` |
| `Resources/Base.lproj/Main.storyboard` | Tab bar layout and the `showCustomColorDetail` / `showInheritedAppearanceDetail` segue definitions |
| `Resources/Assets.xcassets` | App icon, accent color, and tab bar item images |

## Usage

### 1. Enable minimization

```swift
navigationItem.navigationBarMinimization.minimizationBehavior = .onScrollDown
navigationItem.navigationBarMinimization.safeAreaAdjustment = .enabled
```

When `safeAreaAdjustment` is set to `.enabled`, the safe area shrinks along with the bar.
Because the background view is anchored to the top of the safe area, its height follows automatically.

### 2. Install the background view

```swift
override func viewDidLoad() {
    super.viewDidLoad()
    configureTableView()
    // Place in front of the table view and behind the NavigationBar
    installNavigationBarBackgroundView(backgroundColor: .systemBlue)
}
```

If you call this after adding other subviews (such as a table view), the background view is placed in front of them.
Because the NavigationBar sits in front of it in the `UINavigationController` view hierarchy, the background view is drawn behind the bar.
The background view has `isUserInteractionEnabled = false`, so it does not block interaction with the content behind it.

### 3. Update the alpha

Call `updateNavigationBarBackgroundView()` at the following points:

```swift
override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    updateNavigationBarBackgroundView()
}

override func viewSafeAreaInsetsDidChange() {
    super.viewSafeAreaInsetsDidChange()
    updateNavigationBarBackgroundView()
}

func scrollViewDidScroll(_ scrollView: UIScrollView) {
    updateNavigationBarBackgroundView()
}
```

When the bar layout changes (for example, on rotation), discard the reference value:

```swift
override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
    super.viewWillTransition(to: size, with: coordinator)
    resetNavigationBarBackgroundView()
}
```

### 4. Restore the trimmed area on push

Call `restoreNavigationBarBackgroundViewForPush()` from `viewWillDisappear(_:)`:

```swift
override func viewWillDisappear(_ animated: Bool) {
    super.viewWillDisappear(animated)
    restoreNavigationBarBackgroundViewForPush()
}
```

The trimmed area is restored only when another screen is pushed on top (this screen stays in the navigation stack).
It does nothing when the screen is popped.

### 5. Configure the reserved region adjustment (optional)

Pass `NavigationBarBackgroundReservedRegionOptions` when installing the background view:

```swift
// Keep the full width when iPhone Duo is unfolded and held in portrait.
// On the left side, let the view extend 0.75 title characters into the reserved region.
installNavigationBarBackgroundView(
    backgroundColor: .systemBlue,
    reservedRegionOptions: .init(
        disabledConditions: [.unfoldedPortrait],
        allowedLeftOverhang: .titleCharacters(0.75)
    )
)
```

The allowed overhang is set separately for each side with `NavigationBarBackgroundReservedRegionOptions.Overhang`:
`.points(_)` specifies a width in points, and `.titleCharacters(_)` specifies a number of characters,
using the `pointSize` of the NavigationBar title font as the width of one character.
The width is recalculated from the font at every layout pass, so it follows Dynamic Type changes.

To adjust the title when it gets too close to a reserved region on the left, set `titleAdjustmentHandler`:

```swift
var options = NavigationBarBackgroundReservedRegionOptions()
options.titleAdjustmentHandler = { [weak self] isAdjustmentNeeded in
    // For example, switch the title alignment or add leading space
    self?.navigationItem.largeTitleDisplayMode = isAdjustmentNeeded ? .never : .automatic
}
installNavigationBarBackgroundView(backgroundColor: .systemBlue, reservedRegionOptions: options)
```

You can also change `navigationBarBackgroundView?.reservedRegionOptions` at runtime.
The new options are evaluated in the next layout pass.

### 6. Use the background color from `scrollEdgeAppearance` (optional)

Call `applyNavigationBarBackgroundColorFromScrollEdgeAppearance(mode:)` after installing the background view
to apply the `backgroundColor` of `scrollEdgeAppearance` to the background view:

```swift
override func viewDidLoad() {
    super.viewDidLoad()

    let appearance = UINavigationBarAppearance()
    appearance.configureWithOpaqueBackground()
    appearance.backgroundColor = .systemTeal
    navigationItem.scrollEdgeAppearance = appearance

    configureTableView()
    installNavigationBarBackgroundView(backgroundColor: .systemBlue)

    // Apply the color to the background view only and make the NavigationBar transparent
    applyNavigationBarBackgroundColorFromScrollEdgeAppearance(mode: .backgroundViewOnly)

    // Or apply the color to both the background view and the NavigationBar
    // applyNavigationBarBackgroundColorFromScrollEdgeAppearance(mode: .backgroundViewAndNavigationBar)
}
```

The appearance is looked up in the following order:

1. `navigationItem.scrollEdgeAppearance` of the view controller
2. `navigationController.navigationBar.scrollEdgeAppearance`

The NavigationBar is updated by replacing the `standardAppearance`, `scrollEdgeAppearance`, `compactAppearance`,
and `compactScrollEdgeAppearance` of this view controller's `navigationItem` with a copy of the source appearance,
so other screens are not affected. Title attributes and other settings are kept; only the background changes.
To use `navigationBar.scrollEdgeAppearance`, call the method while the view controller is in the navigation stack.
You can call it again (for example, to switch modes); the originally inherited color is reused.

## API

| API | Description |
| --- | --- |
| `installNavigationBarBackgroundView(backgroundColor:reservedRegionOptions:)` | Installs and returns the background view. If it is already installed, only updates its background color and options |
| `updateNavigationBarBackgroundView()` | Updates the background view's `alpha` based on how much of the bar is visible |
| `resetNavigationBarBackgroundView()` | Discards the reference value used to calculate the alpha (the bar's frame when fully visible) |
| `restoreNavigationBarBackgroundViewForPush()` | Restores the area trimmed for reserved regions when another screen is pushed |
| `applyNavigationBarBackgroundColorFromScrollEdgeAppearance(mode:)` | Applies the `backgroundColor` of `scrollEdgeAppearance` to the background view (and the NavigationBar, depending on the mode). Returns the applied color, or `nil` if the background view isn't installed or no color is found |
| `navigationBarBackgroundView` | The installed background view, or `nil` if it has not been installed |
| `NavigationBarBackgroundView.reservedRegionOptions` | The options for the reserved region adjustment. Changing it triggers a new layout pass |
| `UIView.applyBottomGradientShadow(color:height:opacity:)` | Adds a gradient shadow below the bottom edge of the view. Unlike a layer shadow, it doesn't spread to the left, right, or top, so it follows the trimmed width of the background view and fades with its alpha. If already added, updates it with the new settings |

### `NavigationBarBackgroundReservedRegionOptions`

| Property | Default | Description |
| --- | --- | --- |
| `isEnabled` | `true` | When `false`, the background view always uses the full width |
| `disabledConditions` | `[]` | Situations in which the adjustment is skipped and the full width is used |
| `allowedLeftOverhang` | `.zero` | How far the view may extend into a reserved region on the left edge. Only the overlap beyond this value is trimmed |
| `allowedRightOverhang` | `.zero` | How far the view may extend into a reserved region on the right edge. Only the overlap beyond this value is trimmed |
| `titleAdjustmentHandler` | `nil` | Called on the main actor when the need for a title adjustment changes. It becomes `true` while the device is folded and a reserved region touches the left edge of the background view's band, and `false` when that is no longer the case. Evaluated only while the screen is the top view controller, independently of `isEnabled` and `disabledConditions` |

| `Overhang` | Description |
| --- | --- |
| `.points(_)` | A width in points |
| `.titleCharacters(_)` | A number of characters, using the `pointSize` of the NavigationBar title font as one character. The font is looked up from the `standardAppearance` of `navigationItem`, then of `navigationBar`; if neither specifies one, the `.headline` text style is used |
| `.zero` | No overhang (same as `.points(0)`). Negative values are treated as 0 |

| Condition | Description |
| --- | --- |
| `.unfoldedPortrait` | The device is unfolded (a hinge division region exists) and in portrait orientation, such as iPhone Duo unfolded and held upright |
| `.unfoldedLandscape` | The device is unfolded and in landscape orientation |
| `.portrait` | Portrait orientation, regardless of the fold state |
| `.landscape` | Landscape orientation, regardless of the fold state |

The state (the bar's frame when fully visible) is stored in `NavigationBarBackgroundView` itself.
You don't need to add any stored properties to your view controllers.

### `NavigationBarBackgroundColorInheritanceMode`

| Mode | Background view | NavigationBar |
| --- | --- | --- |
| `.backgroundViewAndNavigationBar` | Uses the `backgroundColor` of `scrollEdgeAppearance` | Uses the same color in every appearance state, so it doesn't change on scroll |
| `.backgroundViewOnly` | Uses the `backgroundColor` of `scrollEdgeAppearance` | Becomes transparent, so the background view shows through the bar |

## How It Works

### Height tracking

The background view uses these constraints:

- Top: `view.topAnchor` (extends into the status bar area)
- Bottom: `view.safeAreaLayoutGuide.topAnchor` (= the bottom of the NavigationBar)

This way, the height changes automatically as the large title expands or collapses and as the bar is minimized.

### Alpha calculation

The calculation does not depend on the status bar height.
Instead, it uses the range from the top to the bottom of the NavigationBar when fully visible,
and treats the position of the current visible bottom within that range as the progress.

```
progress = (visible bottom - top of the fully visible bar) / height of the fully visible bar
alpha    = clamp(progress, 0, 1)
```

- Fully visible: visible bottom = bottom of the bar → `alpha = 1`
- Fully hidden: visible bottom = top of the bar → `alpha = 0`

The visible bottom is the topmost of the following three values:

1. The top of the safe area (`view.safeAreaInsets.top`)
2. The bottom of the NavigationBar
3. The bottom of the content view inside the NavigationBar

The "frame of the fully visible bar" is recorded as the frame at which the bar's bottom edge was lowest.
When `isNavigationBarHidden` is `true`, the alpha is set to `0`.
If the value changes by a large amount (more than 0.5) during a minimization animation, the change is animated over 0.25 seconds.

### Support for devices with a vertical bar (iPhone Duo)

When iPhone Duo is unfolded and held in portrait orientation, it behaves differently from a regular iPhone:

- The status bar moves to the side, and `window.safeAreaInsets.top` becomes 0
- The NavigationBar is placed below it (for example, at y = 24)
- When minimized, neither the `UINavigationBar` frame nor the safe area changes. Only the content view inside the bar slides up and disappears

To handle this, the sample combines a progress calculation that is independent of the status bar height with a check based on the content view's position.
The content view is found as a visible subview with the same size as the bar.
It does not rely on private class names.

### Reserved region adjustment

`UIView.ReservedRegion` (iOS 27.1 or later) describes areas of a view that another entity occupies,
such as the status area on the side of iPhone Duo, the Dynamic Island, or window controls.

- There is no API that reports changes to reserved regions. Each time `updateNavigationBarBackgroundView()` runs,
  the sample queries the active `.occlusion` regions and compares the result with the last applied value to detect changes.
- Only regions that overlap the background view's band (from the top of the screen to the bottom of the NavigationBar) are considered.
  A region that touches the left edge trims the view from the left edge to the region's right edge. A region that touches the right edge trims it from the region's left edge to the right edge.
  Regions that span the full width (such as the status bar region reported on some iPhone models) or touch neither edge are ignored, because trimming one side cannot avoid them.
- `allowedLeftOverhang` and `allowedRightOverhang` are subtracted from the trimmed width on each side.
- The left and right constraints use `leftAnchor` / `rightAnchor` (not leading/trailing), so they refer to the physical edges and don't flip in right-to-left layouts.
- Changes are animated over 0.25 seconds. During a screen transition, they are animated alongside the transition. The first value is applied without animation.
- The adjustment is applied only while the screen is the top view controller. After `restoreNavigationBarBackgroundViewForPush()` restores the full width, it stays that way until the screen becomes the top again (for example, after a pop).

### Fold state and orientation detection

- **Unfolded**: the device is treated as unfolded when a `.division` region (the hinge) exists.
  When iPhone Duo is opened flat, the hinge region is reported as **inactive**, so inactive regions are included (`options: .includeInactive`).
- **Orientation**: determined by `windowScene.effectiveGeometry.interfaceOrientation`. If it isn't available, the view's aspect ratio is used.

## Notes

- Detecting the content view inside the NavigationBar depends on the view hierarchy structure. If the structure changes in a future version of iOS and the content view can't be found, the calculation falls back to using only the safe area and the bar's frame.
- If you don't call the update from `scrollViewDidScroll(_:)`, tracking during interactive scrolling becomes less smooth.
- Reserved region changes are detected only when layout callbacks run. If the system changes a reserved region without triggering a layout pass, the change is picked up at the next layout.
- The unfolded detection assumes that no hinge `.division` region is reported while the device is folded. If that doesn't hold, consider observing `UIHinge.Status` with `UIHingeInteraction` instead.

## License

[MIT License](LICENSE)

Copyright (c) 2026 Kaname Noto
