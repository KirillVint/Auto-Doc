//
//  NewsViewController.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import UIKit

/// Экран новостной ленты с UICollectionView и Diffable Data Source.
final class NewsViewController: UIViewController {

    // MARK: - Types

    /// В diffable data source используем в качестве идентификатора только `NewsItem.id` (Int),
    /// чтобы не тянуть `NewsItem` в generic c требованием `Sendable`.
    typealias ItemID = Int
    typealias DataSource = UICollectionViewDiffableDataSource<NewsSection, ItemID>
    typealias Snapshot = NSDiffableDataSourceSnapshot<NewsSection, ItemID>

    // MARK: - Dependencies

    private let viewModel: NewsViewModel

    // MARK: - UI

    private let contentView = NewsView()

    // MARK: - DataSource

    private var dataSource: DataSource?

    /// Кэш соответствия идентификаторам элементов, чтобы по `ItemID` получать `NewsItem`.
    private var itemsByID: [ItemID: NewsItem] = [:]

    /// Текущий набор раскрытых элементов по `NewsItem.id` (заложено под пункт 7 плана).
    private var expandedIDs: Set<ItemID> = []

    // MARK: - Init

    init(viewModel: NewsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func loadView() {
        view = contentView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Новости"
        navigationController?.navigationBar.prefersLargeTitles = true

        configureDataSource()
        applySnapshot(items: [])
    }

    // MARK: - Setup

    private func configureDataSource() {
        let cellRegistration = UICollectionView.CellRegistration<UICollectionViewCell, ItemID> { [weak self] (cell: UICollectionViewCell, _: IndexPath, id: ItemID) in
            guard let item = self?.itemsByID[id] else { return }

            var content = UIListContentConfiguration.subtitleCell()
            content.text = item.title
            content.secondaryText = DateFormatter.localizedString(
                from: item.publishedDate,
                dateStyle: .medium,
                timeStyle: .short
            )
            content.textProperties.numberOfLines = 2
            cell.contentConfiguration = content
        }

        dataSource = DataSource(collectionView: contentView.collectionView) { (collectionView: UICollectionView, indexPath: IndexPath, itemIdentifier: ItemID) -> UICollectionViewCell? in
            let section = NewsSection(rawValue: indexPath.section) ?? NewsSection.news
            switch section {
            case .news:
                return collectionView.dequeueConfiguredReusableCell(
                    using: cellRegistration,
                    for: indexPath,
                    item: itemIdentifier
                )
            case .loading:
                return UICollectionViewCell()
            }
        }
    }

    // MARK: - Snapshot

    /// Применяет snapshot к diffable data source для массива `NewsItem`.
    func applySnapshot(items: [NewsItem], expandedIDs: Set<ItemID> = [], animatingDifferences: Bool = true) {
        self.expandedIDs = expandedIDs
        self.itemsByID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

        var snapshot = Snapshot()
        snapshot.appendSections([NewsSection.news])
        let ids = items.map { $0.id }
        snapshot.appendItems(ids, toSection: NewsSection.news)

        guard let dataSource = dataSource else { return }
        dataSource.apply(snapshot, animatingDifferences: animatingDifferences)
    }
}
