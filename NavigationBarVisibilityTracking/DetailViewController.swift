//
//  DetailViewController.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/07.
//

import UIKit

class DetailViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        // Storyboard 上のサブビューより前面、NavigationBar より背面に配置する
        installNavigationBarBackgroundView(backgroundColor: .systemTeal)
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

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}
