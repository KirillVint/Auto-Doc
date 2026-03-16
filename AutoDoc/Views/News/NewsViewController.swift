//
//  NewsViewController.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import UIKit
import Combine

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

    // MARK: - Combine

    private var cancellables: Set<AnyCancellable> = []

    // MARK: - UI

    private let contentView = NewsView()

    // MARK: - DataSource

    private var dataSource: DataSource?

    /// Кэш соответствия идентификаторам элементов, чтобы по `ItemID` получать `NewsItem`.
    private var itemsByID: [ItemID: NewsItem] = [:]

    /// Текущий набор раскрытых элементов по `NewsItem.id`.
    private var expandedIDs: Set<ItemID> = []

    /// Флаг, чтобы не запрашивать первую страницу несколько раз.
    private var didLoadInitialPage = false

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

        contentView.collectionView.delegate = self

        configureDataSource()
        bindViewModel()
        
        applySnapshot(items: [])
    }

    // MARK: - Setup

    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private func bindViewModel() {
        viewModel.$items
            .receive(on: DispatchQueue.main)
            .sink { [weak self] items in
                guard let self = self else { return }
                self.applySnapshot(items: items, expandedIDs: self.expandedIDs, animatingDifferences: true)
            }
            .store(in: &cancellables)
    }

    private func configureDataSource() {
        let cellRegistration = UICollectionView.CellRegistration<NewsCell, ItemID> { [weak self] (cell: NewsCell, _: IndexPath, id: ItemID) in
            guard
                let self = self,
                let item = self.itemsByID[id]
            else {
                return
            }

            let isExpanded = self.expandedIDs.contains(id)
            cell.delegate = self
            cell.configure(with: item, isExpanded: isExpanded, dateFormatter: self.dateFormatter)

            // Загрузка изображения (если есть URL) через кэш.
            let url = item.titleImageUrl
            cell.setImageURL(url)

            if let url {
                Task {
                    let image = try? await ImageCache.shared.image(for: url)
                    await MainActor.run {
                        // Ячейка могла переиспользоваться под другой id, поэтому проверяем.
                        guard let currentIndexPath = self.contentView.collectionView.indexPath(for: cell),
                              let currentID = self.dataSource?.itemIdentifier(for: currentIndexPath),
                              currentID == id
                        else { return }
                        cell.setImage(image)
                    }
                }
            }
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

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        guard !didLoadInitialPage else { return }
        didLoadInitialPage = true

        Task {
            await viewModel.loadFirstPage()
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
        snapshot.reloadItems(ids)

        guard let dataSource = dataSource else { return }
        dataSource.apply(snapshot, animatingDifferences: animatingDifferences)
    }
}

// MARK: - NewsCellDelegate

extension NewsViewController: NewsCellDelegate {
    func newsCellDidTapReadMore(_ cell: NewsCell) {
        guard
            let indexPath = contentView.collectionView.indexPath(for: cell),
            let itemID = dataSource?.itemIdentifier(for: indexPath)
        else {
            return
        }

        // Только раскрываем.
        guard !expandedIDs.contains(itemID) else { return }
        expandedIDs.insert(itemID)

        // Обновляем только конкретный элемент без пересчёта snapshot
        guard var snapshot = dataSource?.snapshot() else { return }
        snapshot.reconfigureItems([itemID])
        dataSource?.apply(snapshot, animatingDifferences: false)
    }
}

// MARK: - UICollectionViewDelegate

extension NewsViewController: UICollectionViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let height = scrollView.bounds.height

        guard contentHeight > 0 else { return }

        // Триггерим подгрузку следующей страницы, когда пользователь приблизился к концу списка.
        if offsetY > contentHeight - height * 1.5 {
            Task {
                await viewModel.loadNextPage()
            }
        }
    }
}

