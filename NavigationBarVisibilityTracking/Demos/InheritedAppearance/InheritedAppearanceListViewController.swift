//
//  InheritedAppearanceListViewController.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/08.
//

import UIKit

class InheritedAppearanceListViewController: UIViewController {

    // MARK: - Properties

    /// 仮のデータ（20件）
    private let items: [String] = (1...20).map { "Item \($0)" }

    /// データを表示する UITableView
    private let tableView = UITableView(frame: .zero, style: .plain)

    private let cellReuseIdentifier = "Cell"

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Appearance"
        configureNavigationBarAppearance()
        configureNavigationBarMinimization()
        configureTableView()
        // tableView より前面、NavigationBar より背面に配置する
        // iPhone Duo を開いて縦向きにした場合は予約領域があっても全幅のままにする
        // 左側の予約領域へはタイトルフォント 0.75 文字分はみ出させ、タイトルと帯の左端の間に余裕を持たせる
        // 背景色は直後に scrollEdgeAppearance から引き継ぐため、ここでは仮の色を指定する
        installNavigationBarBackgroundView(
            backgroundColor: .clear,
            reservedRegionOptions: .init(
                disabledConditions: [.unfoldedPortrait],
                allowedLeftOverhang: .titleCharacters(0.75)
            )
        )
        // navigationBar.scrollEdgeAppearance の背景色を背面ビューにのみ適用し、NavigationBar の背景は透明にする
        applyNavigationBarBackgroundColorFromScrollEdgeAppearance(mode: .backgroundViewOnly)
        configureNavigationBarBackgroundShadow()
    }

    // MARK: - Setup

    /// NavigationBar の scrollEdgeAppearance に背景色を設定する。
    ///
    /// navigationItem ではなく navigationController の navigationBar に設定することで、
    /// 同じナビゲーションスタックに push される画面（InheritedAppearanceDetailViewController）にも外観が引き継がれる。
    /// 本タブ専用の UINavigationController のため、他のタブの NavigationBar には影響しない。
    private func configureNavigationBarAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .systemMint

        navigationController?.navigationBar.scrollEdgeAppearance = appearance
    }

    /// NavigationBar 背面ビューの下端にグラデーションの影を付ける。
    ///
    /// NavigationBar の背景は透明（.backgroundViewOnly）なため、背面ビューの帯の下端に影を付ける。
    /// レイヤーの shadow と異なり左右には広がらないため、予約領域で帯の幅が縮んでも左右端に影が出ない。
    /// 背面ビューの alpha に連動して、ミニマイズ時は影もフェードする。
    /// `installNavigationBarBackgroundView(backgroundColor:reservedRegionOptions:)` の後に呼び出すこと。
    private func configureNavigationBarBackgroundShadow() {
        navigationBarBackgroundView?.applyBottomGradientShadow(color: .darkGray, height: 10, opacity: 0.6)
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

extension InheritedAppearanceListViewController: UITableViewDataSource {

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

extension InheritedAppearanceListViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        performSegue(withIdentifier: "showInheritedAppearanceDetail", sender:nil)
        
        tableView.deselectRow(at: indexPath, animated: true)
    }

    /// スクロールによるインタラクティブなバー移動にも追従させる
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateNavigationBarBackgroundView()
    }
}
