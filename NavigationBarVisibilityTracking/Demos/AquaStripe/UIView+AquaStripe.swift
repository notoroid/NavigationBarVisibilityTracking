//
//  UIView+AquaStripe.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/11.
//

import UIKit

extension UIColor {

    /// Mac OS X の Aqua インターフェイス（シートやツールバー）風の、白とグレイが交互に並ぶ細かい横ストライプ。
    ///
    /// ストライプ 1 周期分の画像を生成し、パターン画像の色として返す。
    /// backgroundColor に設定すると、ビューの大きさにかかわらず画像が敷き詰められる（Fill される）。
    static let aquaStripe = UIColor(patternImage: makeAquaStripeImage())

    /// 白 3pt・グレイ 3pt の 2 本で 1 周期となるストライプ画像を生成する。
    ///
    /// 画面のスケールで描画するため、Retina ディスプレイでもストライプがぼやけない。
    private static func makeAquaStripeImage() -> UIImage {
        let lineHeight: CGFloat = 3.5
        let colors: [UIColor] = [
            UIColor(white: 1.0, alpha: 1),
            UIColor(white: 0.925, alpha: 1)
        ]
        let size = CGSize(width: 1, height: lineHeight * CGFloat(colors.count))
        let renderer = UIGraphicsImageRenderer(size: size, format: .preferred())
        return renderer.image { context in
            for (index, color) in colors.enumerated() {
                color.setFill()
                context.fill(CGRect(x: 0, y: lineHeight * CGFloat(index), width: size.width, height: lineHeight))
            }
        }
    }
}

/// ビューの下端の内側に配置し、グラデーションで内側の影（inner shadow）を表現するビュー。
///
/// `UIView.applyAquaInnerShadow(color:height:opacity:)` で配置する。
/// Aqua のツールバーのように、下端の境界線へ向かって徐々に暗くなる表現を再現する。
final class AquaInnerShadowView: UIView {

    override class var layerClass: AnyClass { CAGradientLayer.self }

    private var gradientLayer: CAGradientLayer {
        // layerClass で CAGradientLayer を指定しているため必ず成功する
        layer as! CAGradientLayer
    }

    /// 影の色と、下端（親ビューの下端に接する側）での不透明度を設定する。
    ///
    /// 上端は透明、下端に近づくほど急に濃くなるよう、中間に色の分岐点を置く。
    fileprivate func configure(color: UIColor, opacity: CGFloat) {
        let stops: [(location: NSNumber, alpha: CGFloat)] = [
            (0.0, 0.0),
            (0.45, 0.15),
            (0.8, 0.5),
            (1.0, 1.0)
        ]
        gradientLayer.colors = stops.map { color.withAlphaComponent(opacity * $0.alpha).cgColor }
        gradientLayer.locations = stops.map(\.location)
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1.0)
    }
}

extension UIView {

    /// ビューの下端の内側にグラデーションの影と境界線を付ける。
    ///
    /// 影用のビューと境界線用のビューをサブビューとして下端の内側に配置し、左右端を制約で本ビューに合わせる。
    /// そのため本ビューの幅が制約のアニメーションで変化しても左右端が追従し、
    /// 本ビューの alpha に連動して影もフェードする。
    /// 既に配置済みの場合は、新しい設定で更新する。
    @discardableResult
    func applyAquaInnerShadow(color: UIColor = .black,
                              height: CGFloat = 6,
                              opacity: CGFloat = 0.12,
                              separatorColor: UIColor = UIColor(white: 0.6, alpha: 1)) -> AquaInnerShadowView {
        let shadowView: AquaInnerShadowView
        if let existing = subviews.lazy.compactMap({ $0 as? AquaInnerShadowView }).first {
            shadowView = existing
            shadowView.constraints.filter { $0.firstAttribute == .height }.forEach { $0.isActive = false }
        } else {
            shadowView = AquaInnerShadowView()
            shadowView.isUserInteractionEnabled = false
            shadowView.translatesAutoresizingMaskIntoConstraints = false
            addSubview(shadowView)

            // 影の下端に重ねる境界線
            let separatorView = UIView()
            separatorView.isUserInteractionEnabled = false
            separatorView.translatesAutoresizingMaskIntoConstraints = false
            shadowView.addSubview(separatorView)

            NSLayoutConstraint.activate([
                shadowView.bottomAnchor.constraint(equalTo: bottomAnchor),
                shadowView.leftAnchor.constraint(equalTo: leftAnchor),
                shadowView.rightAnchor.constraint(equalTo: rightAnchor),
                separatorView.bottomAnchor.constraint(equalTo: shadowView.bottomAnchor),
                separatorView.leftAnchor.constraint(equalTo: shadowView.leftAnchor),
                separatorView.rightAnchor.constraint(equalTo: shadowView.rightAnchor),
                separatorView.heightAnchor.constraint(equalToConstant: 1)
            ])
        }

        shadowView.heightAnchor.constraint(equalToConstant: height).isActive = true
        shadowView.subviews.first?.backgroundColor = separatorColor
        shadowView.configure(color: color, opacity: opacity)
        return shadowView
    }
}
