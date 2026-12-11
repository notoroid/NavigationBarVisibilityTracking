//
//  InheritedAppearanceDetailViewController.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/08.
//

import UIKit

class InheritedAppearanceDetailViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        // Storyboard 上のサブビューより前面、NavigationBar より背面に配置する
        // 背景色は直後に scrollEdgeAppearance から引き継ぐため、ここでは仮の色を指定する
        installNavigationBarBackgroundView(
            backgroundColor: .clear,
            reservedRegionOptions: .init(
                disabledConditions: [.unfoldedPortrait],
                allowedLeftOverhang: .titleCharacters(0.75)
            )
        )
        // 外観は自身では設定せず、InheritedAppearanceListViewController が navigationBar.scrollEdgeAppearance に
        // 設定した背景色を引き継いで背面ビューにのみ適用し、NavigationBar の背景は透明にする
        applyNavigationBarBackgroundColorFromScrollEdgeAppearance(mode: .backgroundViewOnly)
        // 背面ビューの帯の下端にだけグラデーションの影を付ける（左右には広がらない）
        navigationBarBackgroundView?.applyBottomGradientShadow(color: .darkGray, height: 10, opacity: 0.6)
    }

    // MARK: - Navigation Bar Tracking

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateNavigationBarBackgroundView()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        updateNavigationBarBackgroundView()
    }

    override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        // 回転などでバーの配置が変わるため基準値を取り直す
        resetNavigationBarBackgroundView()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // push で背面に回る場合は予約領域のために除外した部分を復元する
        restoreNavigationBarBackgroundViewForPush()
    }

}
