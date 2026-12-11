//
//  AquaStripeDetailViewController.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/11.
//

import UIKit

class AquaStripeDetailViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        // Storyboard 上のサブビューより前面、NavigationBar より背面に配置する
        // NavigationBar の透明な外観は AquaStripeListViewController で navigationBar に設定したものを引き継ぐ
        installNavigationBarBackgroundView(
            backgroundColor: .aquaStripe,
            reservedRegionOptions: .init(
                disabledConditions: [.unfoldedPortrait],
                allowedLeftOverhang: .titleCharacters(0.75)
            )
        )
        navigationBarBackgroundView?.applyAquaInnerShadow()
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
