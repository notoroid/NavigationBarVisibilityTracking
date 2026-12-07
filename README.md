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

## Requirements

| Item | Version |
| --- | --- |
| iOS Deployment Target | 27.2 or later |
| Xcode | A version that supports the iOS 27 SDK |
| Language | Swift |
| UI Framework | UIKit (Storyboard + code) |

## Project Structure

| File | Description |
| --- | --- |
| `UIViewController+NavigationBarBackground.swift` | The core of this sample. An extension that installs the background view and updates its alpha |
| `ViewController.swift` | A list screen using `UITableView`. Shows how to configure minimization and use the background view |
| `DetailViewController.swift` | The destination screen. Shows how to use the background view on a storyboard-based screen |
| `Main.storyboard` | Screen layout and the `detailSegue` definition |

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

## API

| API | Description |
| --- | --- |
| `installNavigationBarBackgroundView(backgroundColor:)` | Installs and returns the background view. If it is already installed, only updates its background color |
| `updateNavigationBarBackgroundView()` | Updates the background view's `alpha` based on how much of the bar is visible |
| `resetNavigationBarBackgroundView()` | Discards the reference value used to calculate the alpha (the bar's frame when fully visible) |
| `navigationBarBackgroundView` | The installed background view, or `nil` if it has not been installed |

The state (the bar's frame when fully visible) is stored in `NavigationBarBackgroundView` itself.
You don't need to add any stored properties to your view controllers.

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

## Notes

- Detecting the content view inside the NavigationBar depends on the view hierarchy structure. If the structure changes in a future version of iOS and the content view can't be found, the calculation falls back to using only the safe area and the bar's frame.
- If you don't call the update from `scrollViewDidScroll(_:)`, tracking during interactive scrolling becomes less smooth.

## License

[MIT License](LICENSE)

Copyright (c) 2026 Kaname Noto
