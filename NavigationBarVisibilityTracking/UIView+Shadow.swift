//
//  UIView+Shadow.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/08.
//

import UIKit

/// ビューの下端に配置し、グラデーションで影を表現するビュー。
///
/// `UIView.applyBottomGradientShadow(color:height:opacity:)` で配置する。
/// レイヤーの shadow と異なり左右・上方向には広がらないため、親ビューの左右端で正確に切れる。
final class BottomGradientShadowView: UIView {

    override class var layerClass: AnyClass { CAGradientLayer.self }

    private var gradientLayer: CAGradientLayer {
        // layerClass で CAGradientLayer を指定しているため必ず成功する
        layer as! CAGradientLayer
    }

    /// 影の色と、上端（親ビューの下端に接する側）での不透明度を設定する。
    ///
    /// ガウスぼかしの減衰に近づけるため、中間に複数の色の分岐点を置いて下方向へ滑らかに透明にする。
    fileprivate func configure(color: UIColor, opacity: CGFloat) {
        let stops: [(location: NSNumber, alpha: CGFloat)] = [
            (0.0, 1.0),
            (0.3, 0.5),
            (0.65, 0.15),
            (1.0, 0.0)
        ]
        gradientLayer.colors = stops.map { color.withAlphaComponent(opacity * $0.alpha).cgColor }
        gradientLayer.locations = stops.map(\.location)
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1.0)
    }
}

extension UIView {

    /// ビューのレイヤーに shadow を設定する。
    ///
    /// レイヤーの shadow は不透明な描画内容の形状に沿って描画されるため、
    /// 背景が透明なビューではサブビュー（文字など）の形状に影が付く。
    func applyShadow(color: UIColor, radius: CGFloat, offset: CGSize, opacity: Float) {
        layer.shadowColor = color.cgColor
        layer.shadowRadius = radius
        layer.shadowOffset = offset
        layer.shadowOpacity = opacity
    }

    /// ビューの下端にだけグラデーションの影を付ける。
    ///
    /// 影用のビューをサブビューとして下端の外側に配置し、左右端を制約で本ビューに合わせる。
    /// そのため本ビューの幅が制約のアニメーションで変化しても左右端が追従し、
    /// 本ビューの alpha に連動して影もフェードする。
    /// 本ビューの clipsToBounds が true の場合、影は表示されない。
    /// 既に配置済みの場合は、新しい設定で更新する。
    @discardableResult
    func applyBottomGradientShadow(color: UIColor, height: CGFloat, opacity: CGFloat) -> BottomGradientShadowView {
        let shadowView: BottomGradientShadowView
        if let existing = subviews.lazy.compactMap({ $0 as? BottomGradientShadowView }).first {
            shadowView = existing
            shadowView.constraints.filter { $0.firstAttribute == .height }.forEach { $0.isActive = false }
        } else {
            shadowView = BottomGradientShadowView()
            shadowView.isUserInteractionEnabled = false
            shadowView.translatesAutoresizingMaskIntoConstraints = false
            addSubview(shadowView)

            NSLayoutConstraint.activate([
                shadowView.topAnchor.constraint(equalTo: bottomAnchor),
                shadowView.leftAnchor.constraint(equalTo: leftAnchor),
                shadowView.rightAnchor.constraint(equalTo: rightAnchor)
            ])
        }

        shadowView.heightAnchor.constraint(equalToConstant: height).isActive = true
        shadowView.configure(color: color, opacity: opacity)
        return shadowView
    }
}
