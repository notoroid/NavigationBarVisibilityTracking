//
//  UIViewController+NavigationBarBackground.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/07.
//

import UIKit

/// NavigationBar の背面に配置し、バーの位置・高さに連動して伸縮するビュー。
///
/// `UIViewController.installNavigationBarBackgroundView(backgroundColor:)` で配置する。
/// 透明度の算出に必要な状態（完全表示時のバーのフレーム）を本ビュー自身が保持するため、
/// 利用側のビューコントローラーにストアドプロパティを追加する必要はない。
final class NavigationBarBackgroundView: UIView {

    /// NavigationBar が完全に表示されているときのフレーム（ビューコントローラーの view 座標系）。
    /// 透明度を算出する際の基準値として使用する。
    fileprivate var expandedNavigationBarFrame: CGRect?
}

extension UIViewController {

    // MARK: - Public API

    /// 配置済みの NavigationBar 背面ビュー。未配置の場合は nil。
    var navigationBarBackgroundView: NavigationBarBackgroundView? {
        guard isViewLoaded else { return nil }
        return view.subviews.lazy.compactMap { $0 as? NavigationBarBackgroundView }.first
    }

    /// NavigationBar の背面に表示するビューを配置する。
    ///
    /// NavigationBar は UINavigationController のビュー階層上で本ビューより前面にあるため、
    /// 本ビューに追加したサブビューは自動的にバーの背面に描画される。
    /// 下端を safeAreaLayoutGuide.topAnchor（= NavigationBar の下端）に合わせることで、
    /// ラージタイトルの展開・収縮やバーの表示/非表示に応じて高さが自動で追従する。
    ///
    /// 他のサブビュー（テーブルなど）を追加した後に呼び出すと、それらより前面に配置される。
    /// 透明度を追従させるには、以下のタイミングで `updateNavigationBarBackgroundView()` を呼び出すこと。
    /// - `viewDidLayoutSubviews()`
    /// - `viewSafeAreaInsetsDidChange()`
    /// - `scrollViewDidScroll(_:)`
    /// また `viewWillTransition(to:with:)` では `resetNavigationBarBackgroundView()` を呼び出すこと。
    @discardableResult
    func installNavigationBarBackgroundView(backgroundColor: UIColor) -> NavigationBarBackgroundView {
        if let existing = navigationBarBackgroundView {
            existing.backgroundColor = backgroundColor
            return existing
        }

        let backgroundView = NavigationBarBackgroundView()
        backgroundView.backgroundColor = backgroundColor
        // 背面のコンテンツ操作を妨げないようにタッチを透過させる
        backgroundView.isUserInteractionEnabled = false

        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        // 既存のサブビューより前面、NavigationBar より背面に配置する
        view.addSubview(backgroundView)

        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor)
        ])
        return backgroundView
    }

    /// 回転などでバーの配置が変わる際に、透明度算出の基準値を破棄する。
    func resetNavigationBarBackgroundView() {
        navigationBarBackgroundView?.expandedNavigationBarFrame = nil
    }

    /// NavigationBar の表示量に応じて背面ビューの透明度を更新する。
    ///
    /// iPhone Duo のように縦バーを持つ端末では、ステータスバーが側面に移動して
    /// `window.safeAreaInsets.top` が 0 になる一方、NavigationBar はその下（y = 24 など）に配置される。
    /// そのためステータスバーの高さには依存せず、
    /// 「完全表示時の NavigationBar の上端〜下端」の範囲で safe area 上端がどこにあるかを進捗として扱う。
    ///
    /// - 完全表示: safe area 上端 = バー下端 → alpha 1
    /// - 完全に隠れた: safe area 上端 = バー上端 → alpha 0
    ///
    /// ミニマイズ時、通常の iPhone ではバーの移動・縮小や safe area の縮小（safeAreaAdjustment = .enabled）で表現される。
    /// 一方 iPhone Duo を開いて縦向きにした状態では、UINavigationBar 自体のフレームも safe area も変化せず、
    /// バー内部のコンテンツビューだけが上方向へスライドして消える。
    /// そのため safe area 上端・バー下端・コンテンツ下端のうち最も上にあるものを可視下端として扱う。
    func updateNavigationBarBackgroundView() {
        guard let backgroundView = navigationBarBackgroundView,
              let navigationController else { return }

        // バーが非表示（hidesBarsOnSwipe などで隠された状態）なら完全に透明にする
        if navigationController.isNavigationBarHidden {
            backgroundView.alpha = 0
            return
        }

        let navigationBar = navigationController.navigationBar
        let barFrame = navigationBar.convert(navigationBar.bounds, to: view)

        // 下端が最も下にあるときのフレームを「完全表示時」として記録する
        if barFrame.height > 0, barFrame.maxY > (backgroundView.expandedNavigationBarFrame?.maxY ?? 0) {
            backgroundView.expandedNavigationBarFrame = barFrame
        }
        guard let expandedFrame = backgroundView.expandedNavigationBarFrame, expandedFrame.height > 0 else { return }

        // safe area 上端・バー下端・コンテンツ下端のうち、最も上にあるものを現在の可視下端とする
        var visibleBottom = min(view.safeAreaInsets.top, barFrame.maxY)
        if let contentFrame = navigationBarContentFrame(in: navigationBar) {
            visibleBottom = min(visibleBottom, contentFrame.maxY)
        }
        let progress = (visibleBottom - expandedFrame.minY) / expandedFrame.height
        let newAlpha = min(max(progress, 0), 1)

        // ミニマイズはアニメーションで一気に切り替わることがあるため、大きな変化はアニメーションで追従させる
        if abs(newAlpha - backgroundView.alpha) > 0.5 {
            UIView.animate(withDuration: 0.25) {
                backgroundView.alpha = newAlpha
            }
        } else {
            backgroundView.alpha = newAlpha
        }
    }

    // MARK: - Private

    /// NavigationBar 内でタイトルやボタンを保持するコンテンツビューのフレームを view 座標系で返す。
    ///
    /// 背景ビューはステータスバー領域まで上に伸びているため、バーと同じサイズのサブビューを
    /// コンテンツとみなす（プライベートなクラス名には依存しない）。
    /// ミニマイズ時はこのビューが上方向へ移動するため、その位置からバーの可視量を判断できる。
    private func navigationBarContentFrame(in navigationBar: UINavigationBar) -> CGRect? {
        let barSize = navigationBar.bounds.size
        guard let contentView = navigationBar.subviews.first(where: {
            !$0.isHidden
                && abs($0.bounds.width - barSize.width) < 1
                && abs($0.bounds.height - barSize.height) < 1
        }) else { return nil }
        return contentView.convert(contentView.bounds, to: view)
    }
}
