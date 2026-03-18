//
//  NewsCompositionalLayout.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import UIKit

/// Идентификаторы секций новостной ленты.
enum NewsSection: Int, CaseIterable {
    case news = 0
}

struct NewsLayoutBuilder {

    private let estimatedItemHeight: CGFloat = 280

    private let contentInsets = NSDirectionalEdgeInsets(
        top: 16,
        leading: 16,
        bottom: 16,
        trailing: 16
    )

    private let interItemSpacing: CGFloat = 16

    private let lineSpacing: CGFloat = 12
    
    private let minimumCardWidth: CGFloat = 360

    func makeLayout() -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { sectionIndex, layoutEnvironment in
            guard let section = NewsSection(rawValue: sectionIndex) else { return nil }
            switch section {
            case .news:
                return self.makeNewsSection(layoutEnvironment: layoutEnvironment)
            }
        }
    }

    private func makeNewsSection(layoutEnvironment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let columnsCount = preferredColumnsCount(layoutEnvironment: layoutEnvironment)
        let fraction: CGFloat = 1.0 / CGFloat(columnsCount)

        let itemSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(fraction),
            heightDimension: .estimated(estimatedItemHeight)
        )
        let subitems = (0..<columnsCount).map { _ in NSCollectionLayoutItem(layoutSize: itemSize) }

        let groupSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .estimated(estimatedItemHeight)
        )
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: groupSize, subitems: subitems)
        group.interItemSpacing = .fixed(interItemSpacing)

        let section = NSCollectionLayoutSection(group: group)
        section.contentInsets = contentInsets
        section.interGroupSpacing = lineSpacing

        let footerSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .absolute(56)
        )
        let footer = NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: footerSize,
            elementKind: LoadingFooterView.elementKind,
            alignment: .bottom
        )
        section.boundarySupplementaryItems = [footer]

        return section
    }
    
    private func preferredColumnsCount(layoutEnvironment: NSCollectionLayoutEnvironment) -> Int {
        let traitCollection = layoutEnvironment.traitCollection
        guard traitCollection.horizontalSizeClass == .regular else { return 1 }
        
        let containerWidth = layoutEnvironment.container.effectiveContentSize.width
        let horizontalInsets = contentInsets.leading + contentInsets.trailing
        let availableWidth = max(0, containerWidth - horizontalInsets)
        
        let columns = Int(floor((availableWidth + interItemSpacing) / (minimumCardWidth + interItemSpacing)))
        
        return max(2, min(3, columns))
    }
}
