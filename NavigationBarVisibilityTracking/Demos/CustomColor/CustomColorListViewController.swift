//
//  CustomColorListViewController.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/07.
//

import UIKit

class CustomColorListViewController: UIViewController {

    // MARK: - Properties

    /// 仮のデータ（20件）
    private let items: [String] = (1...20).map { "Item \($0)" }

    /// データを表示する UITableView
    private let tableView = UITableView(frame: .zero, style: .plain)

    private let cellReuseIdentifier = "Cell"

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Custom Color"
        configureNavigationBarAppearance()
        configureNavigationBarMinimization()
        configureTableView()
        // tableView より前面、NavigationBar より背面に配置する
        // iPhone Duo を開いて縦向きにした場合は予約領域があっても全幅のままにする
        installNavigationBarBackgroundView(
            backgroundColor: .systemBlue,
            reservedRegionOptions: .init(
                disabledConditions: [.unfoldedPortrait],
                allowedLeftOverhang: .titleCharacters(0.75)
            )
        )
    }

    // MARK: - Setup

    /// NavigationBar の standardAppearance / scrollEdgeAppearance を設定する。
    ///
    /// - scrollEdgeAppearance: スクロール位置が一番上（エッジ）にあるときの外観。
    /// - standardAppearance:   コンテンツがバーの下にスクロールされているときの外観。
    ///
    /// 両者に異なる色を設定することで、スクロールに応じて NavigationBar の色が切り替わる。
    private func configureNavigationBarAppearance() {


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

extension CustomColorListViewController: UITableViewDataSource {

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

extension CustomColorListViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        performSegue(withIdentifier: "showCustomColorDetail", sender:nil)
        
        tableView.deselectRow(at: indexPath, animated: true)
    }

    /// スクロールによるインタラクティブなバー移動にも追従させる
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateNavigationBarBackgroundView()
    }
}
