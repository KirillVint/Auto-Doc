//
//  NewsView.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import UIKit
import SnapKit

/// Корневая view экрана новостей с UICollectionView и layout'ом.
final class NewsView: UIView {

    let collectionView: UICollectionView

    override init(frame: CGRect) {
        let layout = NewsLayoutBuilder.makeLayout(includeLoadingSection: false)
        self.collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: frame)

        setupCollectionView()
        addConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupCollectionView() {
        collectionView.showsVerticalScrollIndicator = false
        addSubview(collectionView)
    }
    
    private func addConstraints() {
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }
}

