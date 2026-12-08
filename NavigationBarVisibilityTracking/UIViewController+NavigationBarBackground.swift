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

    /// 左右端の制約。予約領域（UIView.ReservedRegion）に重なる分だけ constant を調整する。
    fileprivate var leadingConstraint: NSLayoutConstraint?
    fileprivate var trailingConstraint: NSLayoutConstraint?

    /// 現在適用している左右の除外幅。未適用（初回レイアウト前）の場合は nil。
    fileprivate var appliedHorizontalExclusion: HorizontalExclusion?

    /// 最後に titleAdjustmentHandler へ通知した「タイトルの調整が必要か」の状態。
    fileprivate var isTitleAdjustmentNeeded = false

    /// scrollEdgeAppearance から引き継いだ背景色と、その際に navigationItem へ設定した外観。
    /// 再適用時に、自身が設定した外観（透明化済みなど）から色を取り直してしまわないために保持する。
    fileprivate var appearanceColorInheritance: (sourceColor: UIColor, appliedAppearance: UINavigationBarAppearance)?

    /// 予約領域（UIView.ReservedRegion）に合わせて左右端を調整する際のオプション。
    /// 変更すると次のレイアウトで再評価される。
    var reservedRegionOptions = NavigationBarBackgroundReservedRegionOptions() {
        didSet { superview?.setNeedsLayout() }
    }
}

/// 予約領域（UIView.ReservedRegion）に合わせて NavigationBar 背面ビューの左右端を調整する際のオプション。
struct NavigationBarBackgroundReservedRegionOptions {

    /// 予約領域があっても調整を行わない状況。
    enum Condition: Hashable {
        /// 端末を開いた状態（ヒンジの division 領域がある状態。非アクティブを含む）で縦向き。iPhone Duo を開いて縦にした場合など。
        case unfoldedPortrait
        /// 端末を開いた状態（ヒンジの division 領域がある状態）で横向き。
        case unfoldedLandscape
        /// 開閉状態にかかわらず縦向き。
        case portrait
        /// 開閉状態にかかわらず横向き。
        case landscape

        fileprivate func matches(isUnfolded: Bool, isPortrait: Bool) -> Bool {
            switch self {
            case .unfoldedPortrait: isUnfolded && isPortrait
            case .unfoldedLandscape: isUnfolded && !isPortrait
            case .portrait: isPortrait
            case .landscape: !isPortrait
            }
        }
    }

    /// 予約領域側へのはみ出しを許容する幅の指定方法。
    enum Overhang {
        /// ポイント数で指定する。
        case points(CGFloat)
        /// NavigationBar のタイトルフォントの大きさ（pointSize）を 1 文字分として、文字数で指定する。
        /// レイアウトのたびにフォントから算出するため、Dynamic Type の変更に追従する。
        case titleCharacters(CGFloat)

        /// はみ出しを許容しない。
        static let zero = Overhang.points(0)

        /// 許容する幅（pt）を返す。負の値は 0 として扱う。
        fileprivate func width(titleFont: @autoclosure () -> UIFont) -> CGFloat {
            switch self {
            case .points(let points): max(points, 0)
            case .titleCharacters(let count): max(titleFont().pointSize * count, 0)
            }
        }
    }

    /// 予約領域に合わせた調整を行うかどうか。false の場合は常に全幅で表示する。
    var isEnabled: Bool = true

    /// 予約領域があっても調整を行わない状況。いずれかに該当すると全幅で表示する。
    var disabledConditions: Set<Condition> = []

    /// 左側の予約領域側へのはみ出しを許容する幅。
    /// 重なり幅からこの値を差し引いた分だけ除外する（重なりがこの値以下なら除外しない）。
    var allowedLeftOverhang: Overhang = .zero

    /// 右側の予約領域側へのはみ出しを許容する幅。
    /// 重なり幅からこの値を差し引いた分だけ除外する（重なりがこの値以下なら除外しない）。
    var allowedRightOverhang: Overhang = .zero

    /// タイトルの調整が必要かどうかが切り替わったときに、メインアクター上で呼ばれるクロージャー。
    ///
    /// 端末を閉じた状態で、背面ビューの帯の左端に接する予約領域があるときに「調整が必要（true）」となる。
    /// 左側の予約領域にタイトルが近づきすぎる場合に、利用側でタイトルの揃え方などを切り替えるために使用する。
    /// 調整が不要（false）に戻ったときも呼ばれるため、元に戻す処理もここで行う。
    /// ビューコントローラーが最前面にいる間だけ判定し、`isEnabled` や `disabledConditions` とは独立して判定する。
    var titleAdjustmentHandler: (@MainActor (_ isAdjustmentNeeded: Bool) -> Void)?
}

/// scrollEdgeAppearance の背景色を NavigationBar 背面ビューへ適用する際のモード。
enum NavigationBarBackgroundColorInheritanceMode {
    /// 背景色を背面ビューと NavigationBar の両方に適用する。
    /// NavigationBar はスクロール位置にかかわらず（standardAppearance でも）同じ背景色で表示される。
    case backgroundViewAndNavigationBar
    /// 背景色を背面ビューにのみ引き継ぐ。
    /// NavigationBar の背景は透明にし、背面ビューの色がバー越しに見えるようにする。
    case backgroundViewOnly
}

/// 予約領域と重なるために除外する左右の幅。
fileprivate struct HorizontalExclusion: Equatable {
    var left: CGFloat
    var right: CGFloat

    static let zero = HorizontalExclusion(left: 0, right: 0)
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
    /// また `viewWillTransition(to:with:)` では `resetNavigationBarBackgroundView()` を、
    /// `viewWillDisappear(_:)` では `restoreNavigationBarBackgroundViewForPush()` を呼び出すこと。
    ///
    /// 左右端は予約領域（UIView.ReservedRegion）に重なる部分を除外するよう、
    /// `updateNavigationBarBackgroundView()` の中でアニメーション付きで調整される。
    /// 調整の有効/無効や無効にする状況、はみ出しの許容幅は `reservedRegionOptions` で指定する。
    @discardableResult
    func installNavigationBarBackgroundView(
        backgroundColor: UIColor,
        reservedRegionOptions: NavigationBarBackgroundReservedRegionOptions = .init()
    ) -> NavigationBarBackgroundView {
        if let existing = navigationBarBackgroundView {
            existing.backgroundColor = backgroundColor
            existing.reservedRegionOptions = reservedRegionOptions
            return existing
        }

        let backgroundView = NavigationBarBackgroundView()
        backgroundView.backgroundColor = backgroundColor
        backgroundView.reservedRegionOptions = reservedRegionOptions
        // 背面のコンテンツ操作を妨げないようにタッチを透過させる
        backgroundView.isUserInteractionEnabled = false

        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        // 既存のサブビューより前面、NavigationBar より背面に配置する
        view.addSubview(backgroundView)

        // 予約領域の除外は物理的な左辺・右辺で扱うため、RTL で反転しない left / right を使う
        let leadingConstraint = backgroundView.leftAnchor.constraint(equalTo: view.leftAnchor)
        let trailingConstraint = backgroundView.rightAnchor.constraint(equalTo: view.rightAnchor)
        backgroundView.leadingConstraint = leadingConstraint
        backgroundView.trailingConstraint = trailingConstraint

        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            leadingConstraint,
            trailingConstraint,
            backgroundView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor)
        ])
        return backgroundView
    }

    /// scrollEdgeAppearance の背景色を NavigationBar 背面ビューに適用する。
    ///
    /// 参照する外観は次の優先順で決定する。
    /// 1. 本ビューコントローラーの `navigationItem.scrollEdgeAppearance`
    /// 2. `navigationController.navigationBar.scrollEdgeAppearance`
    ///
    /// NavigationBar への反映は本ビューコントローラーの navigationItem の外観を差し替えて行うため、
    /// 他の画面の NavigationBar の見た目には影響しない。
    /// `installNavigationBarBackgroundView(backgroundColor:reservedRegionOptions:)` の後に呼び出すこと。
    /// `navigationBar.scrollEdgeAppearance` を参照する場合は、ナビゲーションスタックに追加済みである必要がある。
    ///
    /// - Parameter mode: 背景色の適用先。
    /// - Returns: 適用した背景色。背面ビューが未配置、または外観・背景色が見つからない場合は nil（何も変更しない）。
    @discardableResult
    func applyNavigationBarBackgroundColorFromScrollEdgeAppearance(
        mode: NavigationBarBackgroundColorInheritanceMode
    ) -> UIColor? {
        guard let backgroundView = navigationBarBackgroundView else { return nil }

        let sourceColor: UIColor
        let sourceAppearance: UINavigationBarAppearance
        if let inheritance = backgroundView.appearanceColorInheritance,
           navigationItem.scrollEdgeAppearance === inheritance.appliedAppearance {
            // 前回このメソッドで設定した外観のままであれば、引き継いだ元の色を使う
            sourceColor = inheritance.sourceColor
            sourceAppearance = inheritance.appliedAppearance
        } else if let appearance = navigationItem.scrollEdgeAppearance
                    ?? navigationController?.navigationBar.scrollEdgeAppearance,
                  let color = appearance.backgroundColor {
            sourceColor = color
            sourceAppearance = appearance
        } else {
            return nil
        }

        backgroundView.backgroundColor = sourceColor

        // タイトルなどの設定は引き継ぎ、背景のみをモードに応じて差し替える
        let appliedAppearance = sourceAppearance.copy()
        switch mode {
        case .backgroundViewAndNavigationBar:
            appliedAppearance.backgroundColor = sourceColor
        case .backgroundViewOnly:
            appliedAppearance.configureWithTransparentBackground()
        }

        // スクロール位置やバーの高さによって外観が切り替わらないよう、すべての状態に同じ外観を設定する
        navigationItem.scrollEdgeAppearance = appliedAppearance
        navigationItem.standardAppearance = appliedAppearance
        navigationItem.compactAppearance = appliedAppearance
        navigationItem.compactScrollEdgeAppearance = appliedAppearance

        backgroundView.appearanceColorInheritance = (sourceColor, appliedAppearance)
        return sourceColor
    }

    /// 画面が push されて背面に回る際に、予約領域のために除外していた部分を復元する。
    ///
    /// `viewWillDisappear(_:)` から呼び出すこと。
    /// 自身がまだナビゲーションスタックに残っている（= 別の画面が push された）場合のみ復元し、
    /// pop などで取り除かれる場合は何もしない。
    /// 復元後は pop で再び最前面に戻るまで予約領域を反映しない（`updateNavigationBarBackgroundView()` 参照）。
    func restoreNavigationBarBackgroundViewForPush() {
        guard let backgroundView = navigationBarBackgroundView,
              let navigationController,
              navigationController.viewControllers.contains(self),
              navigationController.topViewController !== self else { return }

        applyHorizontalExclusion(.zero, to: backgroundView, animated: true)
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

        // 最前面にいる間だけ予約領域を反映する（push で背面に回った間は復元した状態を保つ）
        if navigationController.topViewController === self {
            updateReservedRegionExclusion(of: backgroundView)
        }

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

    /// 予約領域（UIView.ReservedRegion）の状態を確認し、変化していれば左右の除外幅を更新する。
    ///
    /// 予約領域には変化を通知する API がないため、レイアウト系のコールバックのたびに
    /// アクティブな occlusion 領域を問い合わせ、前回適用した値との差分で状態変化を検知する。
    /// 背面ビューの帯（画面上端〜NavigationBar 下端）と重なる領域のうち、
    /// 左端に接するものは左辺から、右端に接するものは右辺からその端までを除外する。
    /// 全幅にまたがるものや、どちらの端にも接しないものは除外の対象としない。
    /// オプションで無効化されている、または無効にする状況に該当する場合は全幅に戻す。
    private func updateReservedRegionExclusion(of backgroundView: NavigationBarBackgroundView) {
        let bounds = view.bounds
        guard bounds.width > 0 else { return }

        let options = backgroundView.reservedRegionOptions
        let overlap = reservedRegionOverlap(of: backgroundView, in: bounds)

        // 閉じた状態で左端に接する予約領域があればタイトルの調整が必要と通知する（背面ビューの調整可否とは独立）
        let isTitleAdjustmentNeeded = !isDeviceUnfolded && overlap.left > 0
        if isTitleAdjustmentNeeded != backgroundView.isTitleAdjustmentNeeded {
            backgroundView.isTitleAdjustmentNeeded = isTitleAdjustmentNeeded
            options.titleAdjustmentHandler?(isTitleAdjustmentNeeded)
        }

        var exclusion = HorizontalExclusion.zero
        if isReservedRegionAdjustmentApplicable(options) {
            // 許容幅までは予約領域側へのはみ出しを認める
            // 文字数で指定された場合のみタイトルフォントを参照する
            exclusion.left = max(overlap.left - options.allowedLeftOverhang.width(titleFont: navigationBarTitleFont()), 0)
            exclusion.right = max(overlap.right - options.allowedRightOverhang.width(titleFont: navigationBarTitleFont()), 0)
        }

        guard exclusion != backgroundView.appliedHorizontalExclusion else { return }
        // 初回は配置時の状態としてそのまま反映し、以降の変化のみアニメーションさせる
        let animated = backgroundView.appliedHorizontalExclusion != nil && backgroundView.window != nil
        applyHorizontalExclusion(exclusion, to: backgroundView, animated: animated)
    }

    /// 背面ビューの帯（画面上端〜NavigationBar 下端）と重なる予約領域の左右の幅を返す。
    ///
    /// 左端に接するものは左辺から、右端に接するものは右辺からその端までの幅とする。
    /// 全幅にまたがるものや、どちらの端にも接しないものは対象としない。
    private func reservedRegionOverlap(of backgroundView: NavigationBarBackgroundView,
                                       in bounds: CGRect) -> HorizontalExclusion {
        // 背面ビューが覆う縦方向の範囲。横方向は除外前の全幅で判定する
        let band = CGRect(x: bounds.minX, y: bounds.minY,
                          width: bounds.width, height: max(backgroundView.frame.maxY - bounds.minY, 0))

        var result = HorizontalExclusion.zero
        for region in view.reservedRegions(kind: .occlusion) {
            let overlap = region.frame.intersection(band)
            guard !overlap.isNull, overlap.width > 0, overlap.height > 0 else { continue }

            // 全幅にまたがる帯（iPhone 18 Pro などで報告されるステータスバー領域）や
            // 左右どちらの端にも接しない領域は、片側を削っても回避できないため対象外とする
            let touchesLeft = overlap.minX <= bounds.minX
            let touchesRight = overlap.maxX >= bounds.maxX
            guard touchesLeft != touchesRight else { continue }

            if touchesLeft {
                result.left = max(result.left, overlap.maxX - bounds.minX)
            } else {
                result.right = max(result.right, bounds.maxX - overlap.minX)
            }
        }
        return result
    }

    /// NavigationBar のタイトルに使われるフォントを返す。
    ///
    /// navigationItem → navigationBar の standardAppearance の順に titleTextAttributes のフォントを参照し、
    /// 指定がなければシステム既定のタイトルフォント（headline）とみなす。
    private func navigationBarTitleFont() -> UIFont {
        let appearance = navigationItem.standardAppearance ?? navigationController?.navigationBar.standardAppearance
        if let font = appearance?.titleTextAttributes[.font] as? UIFont {
            return font
        }
        return UIFont.preferredFont(forTextStyle: .headline, compatibleWith: traitCollection)
    }

    /// 端末を開いた状態かどうか。
    ///
    /// division 領域（ヒンジ）があれば「開いた状態」とみなす。
    /// iPhone Duo を平らに開いた状態ではヒンジの division 領域は非アクティブとして報告されるため、
    /// 非アクティブな領域も含めて判定する。
    private var isDeviceUnfolded: Bool {
        !view.reservedRegions(kind: .division, options: .includeInactive).isEmpty
    }

    /// 現在の状況で予約領域に合わせた調整を行うかどうかを判定する。
    ///
    /// - 開閉状態: `isDeviceUnfolded` で判定する。
    /// - 向き: シーンのインターフェイスの向きで判定し、取得できなければ view の縦横比で判定する。
    private func isReservedRegionAdjustmentApplicable(_ options: NavigationBarBackgroundReservedRegionOptions) -> Bool {
        guard options.isEnabled else { return false }
        guard !options.disabledConditions.isEmpty else { return true }

        let isUnfolded = isDeviceUnfolded
        let isPortrait: Bool
        if let orientation = view.window?.windowScene?.effectiveGeometry.interfaceOrientation,
           orientation != .unknown {
            isPortrait = orientation.isPortrait
        } else {
            isPortrait = view.bounds.height >= view.bounds.width
        }

        return !options.disabledConditions.contains {
            $0.matches(isUnfolded: isUnfolded, isPortrait: isPortrait)
        }
    }

    /// 左右の除外幅を制約に反映する。
    ///
    /// 画面遷移中であれば遷移アニメーションに同期させ、そうでなければ独自にアニメーションする。
    private func applyHorizontalExclusion(_ exclusion: HorizontalExclusion,
                                          to backgroundView: NavigationBarBackgroundView,
                                          animated: Bool) {
        guard exclusion != backgroundView.appliedHorizontalExclusion else { return }
        backgroundView.appliedHorizontalExclusion = exclusion

        // view の右端に対する制約なので、右側の除外幅は負の値になる
        backgroundView.leadingConstraint?.constant = exclusion.left
        backgroundView.trailingConstraint?.constant = -exclusion.right

        guard animated else { return }
        let layout = { [weak self] in self?.view.layoutIfNeeded() }
        if let transitionCoordinator, transitionCoordinator.isAnimated {
            transitionCoordinator.animate(alongsideTransition: { _ in layout() })
        } else {
            UIView.animate(withDuration: 0.25, delay: 0, options: [.beginFromCurrentState, .curveEaseInOut]) {
                layout()
            }
        }
    }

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
