//
//  AquaStripeListViewController.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/11.
//

import UIKit

class AquaStripeListViewController: UIViewController {

    // MARK: - Properties

    /// 仮のデータ（20件）
    private let items: [String] = (1...20).map { "Item \($0)" }

    /// データを表示する UITableView
    private let tableView = UITableView(frame: .zero, style: .plain)

    private let cellReuseIdentifier = "Cell"

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Aqua"
        configureNavigationBarAppearance()
        configureNavigationBarMinimization()
        configureTableView()
        // tableView より前面、NavigationBar より背面に配置する
        // 背景色にパターン画像の色を指定し、ストライプ画像で背面ビュー全体を Fill する
        installNavigationBarBackgroundView(
            backgroundColor: .aquaStripe,
            reservedRegionOptions: .init(
                disabledConditions: [.unfoldedPortrait],
                allowedLeftOverhang: .titleCharacters(0.75)
            )
        )
        configureNavigationBarBackgroundInnerShadow()
    }

    // MARK: - Setup

    /// NavigationBar の背景を透明にし、背面ビューのストライプがバー越しに見えるようにする。
    ///
    /// navigationItem ではなく navigationController の navigationBar に設定することで、
    /// 同じナビゲーションスタックに push される画面（AquaStripeDetailViewController）にも外観が引き継がれる。
    /// 本タブ専用の UINavigationController のため、他のタブの NavigationBar には影響しない。
    /// ストライプは常に明るい色のため、ダークモードでもタイトルが読めるよう文字色を固定する。
    private func configureNavigationBarAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor.black]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.black]

        let navigationBar = navigationController?.navigationBar
        navigationBar?.standardAppearance = appearance
        navigationBar?.scrollEdgeAppearance = appearance
        navigationBar?.compactAppearance = appearance
        navigationBar?.compactScrollEdgeAppearance = appearance
    }

    /// NavigationBar 背面ビューの下端の内側に、Aqua 風の影と境界線を付ける。
    ///
    /// 背面ビューの内側に配置するため、予約領域で帯の幅が縮んでも左右端に影がはみ出さない。
    /// 背面ビューの alpha に連動して、ミニマイズ時は影もフェードする。
    /// `installNavigationBarBackgroundView(backgroundColor:reservedRegionOptions:)` の後に呼び出すこと。
    private func configureNavigationBarBackgroundInnerShadow() {
        navigationBarBackgroundView?.applyAquaInnerShadow()
    }

    /// スクロールダウン時に NavigationBar を上部へスライドさせて隠す（ミニマイズ）設定。
    ///
    /// safeAreaAdjustment を有効にすることで、バーの収縮に合わせて safe area も縮み、
    /// safe area を基準にしている navigationBarBackgroundView の高さも追従する。
    private func configureNavigationBarMinimization() {
        navigationItem.navigationBarMinimization.minimizationBehavior = .onScrollDown
        navigationItem.navigationBarMinimization.safeAreaAdjustment = .enabled
    }

    /// UITableView をビューに追加し、Auto Layout で全面に配置する。
    private func configureTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: cellReuseIdentifier)

        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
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

// MARK: - UITableViewDataSource

extension AquaStripeListViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: cellReuseIdentifier, for: indexPath)
        var configuration = cell.defaultContentConfiguration()
        configuration.text = items[indexPath.row]
        cell.contentConfiguration = configuration
        return cell
    }
}

// MARK: - UITableViewDelegate

extension AquaStripeListViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        performSegue(withIdentifier: "showAquaStripeDetail", sender: nil)

        tableView.deselectRow(at: indexPath, animated: true)
    }

    /// スクロールによるインタラクティブなバー移動にも追従させる
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateNavigationBarBackgroundView()
    }
}
