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
    private let initialLoadingSpinner = UIActivityIndicatorView(style: .large)

    override init(frame: CGRect) {
        let layout = NewsLayoutBuilder().makeLayout()
        self.collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: frame)

        setupCollectionView()
        setupInitialLoadingSpinner()
        addConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupCollectionView() {
        collectionView.showsVerticalScrollIndicator = false
        addSubview(collectionView)
    }

    private func setupInitialLoadingSpinner() {
        initialLoadingSpinner.hidesWhenStopped = true
        initialLoadingSpinner.stopAnimating()
        addSubview(initialLoadingSpinner)
    }
    
    private func addConstraints() {
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        initialLoadingSpinner.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
    }

    func setInitialLoadingVisible(_ visible: Bool) {
        if visible {
            initialLoadingSpinner.startAnimating()
        } else {
            initialLoadingSpinner.stopAnimating()
        }
    }
}

