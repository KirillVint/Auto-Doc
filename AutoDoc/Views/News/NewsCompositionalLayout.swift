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
    case loading = 1
}

/// Строит Compositional Layout для экрана новостей: одна секция с ячейками по контенту,
/// адаптация под iPad (несколько колонок), опциональная секция с индикатором загрузки.
enum NewsLayoutBuilder {

    /// Оценочная высота ячейки новости (свёрнутой), чтобы поддержать раскрытие по тапу.
    private static let estimatedItemHeight: CGFloat = 280

    /// Отступы контента от краёв коллекции.
    private static let contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)

    /// Горизонтальный интервал между ячейками на iPad.
    private static let interItemSpacing: CGFloat = 16

    /// Вертикальный интервал между ячейками.
    private static let lineSpacing: CGFloat = 12

    /// Высота footer с индикатором загрузки.
    private static let loadingFooterHeight: CGFloat = 56

    /// Создаёт layout для новостной ленты с учётом окружения (iPhone / iPad).
    /// - Parameter includeLoadingSection: если `true`, добавляется вторая секция под индикатор загрузки внизу.
    static func makeLayout(includeLoadingSection: Bool = true) -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { sectionIndex, layoutEnvironment in
            guard let section = NewsSection(rawValue: sectionIndex) else { return nil }
            switch section {
            case .news:
                return makeNewsSection(layoutEnvironment: layoutEnvironment)
            case .loading:
                return includeLoadingSection ? makeLoadingSection() : nil
            }
        }
    }

    /// Секция с ячейками новостей: вертикальный список, размер по контенту (estimated),
    /// на iPad — несколько колонок по `horizontalSizeClass`.
    private static func makeNewsSection(layoutEnvironment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let traitCollection = layoutEnvironment.traitCollection
        let isRegular = traitCollection.horizontalSizeClass == .regular
        let columnsCount = isRegular ? 2 : 1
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

        return section
    }

    /// Секция с одним рядом для индикатора загрузки (footer-ячейка внизу списка).
    private static func makeLoadingSection() -> NSCollectionLayoutSection {
        let itemSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .absolute(loadingFooterHeight)
        )
        let item = NSCollectionLayoutItem(layoutSize: itemSize)

        let groupSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .absolute(loadingFooterHeight)
        )
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: groupSize, subitems: [item])

        let section = NSCollectionLayoutSection(group: group)
        section.contentInsets = contentInsets

        return section
    }
}
