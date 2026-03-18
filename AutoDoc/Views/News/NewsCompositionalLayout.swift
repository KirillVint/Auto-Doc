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

/// Строит Compositional Layout для экрана новостей: одна секция с ячейками по контенту,
/// адаптация под iPad (несколько колонок), опциональная секция с индикатором загрузки.
struct NewsLayoutBuilder {

    /// Оценочная высота ячейки новости (свёрнутой), чтобы поддержать раскрытие по тапу.
    private let estimatedItemHeight: CGFloat = 280

    /// Отступы контента от краёв коллекции.
    private let contentInsets = NSDirectionalEdgeInsets(
        top: 16,
        leading: 16,
        bottom: 16,
        trailing: 16
    )

    /// Горизонтальный интервал между ячейками на iPad.
    private let interItemSpacing: CGFloat = 16

    /// Вертикальный интервал между ячейками.
    private let lineSpacing: CGFloat = 12
    
    /// Минимальная желаемая ширина карточки (чтобы текст не “ломался” на iPad).
    private let minimumCardWidth: CGFloat = 360

    /// Создаёт layout для новостной ленты с учётом окружения (iPhone / iPad).
    func makeLayout() -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { sectionIndex, layoutEnvironment in
            guard let section = NewsSection(rawValue: sectionIndex) else { return nil }
            switch section {
            case .news:
                return self.makeNewsSection(layoutEnvironment: layoutEnvironment)
            }
        }
    }

    /// Секция с ячейками новостей: вертикальный список, размер по контенту (estimated),
    /// на iPad — несколько колонок по `horizontalSizeClass`.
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

        // Footer для индикатора подгрузки: он не является отдельной секцией и не влияет на snapshot.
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
    
    /// Подбирает количество колонок под текущую ширину контейнера.
    /// На iPhone остаёмся в 1 колонке; на iPad (regular) стремимся к 2-3 колонкам.
    private func preferredColumnsCount(layoutEnvironment: NSCollectionLayoutEnvironment) -> Int {
        let traitCollection = layoutEnvironment.traitCollection
        guard traitCollection.horizontalSizeClass == .regular else { return 1 }
        
        let containerWidth = layoutEnvironment.container.effectiveContentSize.width
        let horizontalInsets = contentInsets.leading + contentInsets.trailing
        let availableWidth = max(0, containerWidth - horizontalInsets)
        
        // Формула учитывает промежутки между колонками.
        let columns = Int(floor((availableWidth + interItemSpacing) / (minimumCardWidth + interItemSpacing)))
        
        // 2 колонки — базово для iPad, 3 — для больших экранов/ландшафта.
        return max(2, min(3, columns))
    }
}
