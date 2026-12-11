//
//  UIView+LayerShadow.swift
//  NavigationBarVisibilityTracking
//
//  Created by 能登 要 on 2026/12/08.
//

import UIKit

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
}
