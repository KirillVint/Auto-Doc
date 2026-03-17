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

    private var appliedIDs: [ItemID] = []
    
    private var horizontalSizeClassTraitRegistration: AnyObject?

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

        contentView.collectionView.prefetchDataSource = self

        configureDataSource()
        bindViewModel()
        configureTraitChanges()
        
        applySnapshot(items: [])
    }

    private func configureTraitChanges() {
        if #available(iOS 17.0, *) {
            // iOS 17+: API регистрации изменений трейтов (без deprecated override).
            horizontalSizeClassTraitRegistration = registerForTraitChanges([UITraitHorizontalSizeClass.self]) { [weak self] (_: NewsViewController, _: UITraitCollection) in
                self?.contentView.collectionView.collectionViewLayout.invalidateLayout()
            } as AnyObject
        }
    }
    
    @available(iOS, deprecated: 17.0, message: "Use registerForTraitChanges(_:handler:) instead.")
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        
        // iOS 16 и ниже: при смене size class принудительно пересчитываем layout.
        if #unavailable(iOS 17.0) {
            if previousTraitCollection?.horizontalSizeClass != traitCollection.horizontalSizeClass {
                contentView.collectionView.collectionViewLayout.invalidateLayout()
            }
        }
    }
    
    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        
        // На повороте инвалидируем layout в анимации, чтобы секция пересчиталась под новую ширину.
        coordinator.animate { [weak self] _ in
            self?.contentView.collectionView.collectionViewLayout.invalidateLayout()
        }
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

        viewModel.$isLoading
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isLoading in
                guard let self else { return }
                self.contentView.setInitialLoadingVisible(isLoading && self.viewModel.items.isEmpty)
            }
            .store(in: &cancellables)

        viewModel.$isLoadingMore
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isLoadingMore in
                guard let self else { return }
                self.updateLoadingFooter(isLoading: isLoadingMore)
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
                }
        }

        dataSource?.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
            guard kind == LoadingFooterView.elementKind else { return nil }
            let footer = collectionView.dequeueReusableSupplementaryView(
                ofKind: kind,
                withReuseIdentifier: String(describing: LoadingFooterView.self),
                for: indexPath
            ) as? LoadingFooterView
            footer?.setLoading(self?.viewModel.isLoadingMore == true)
            return footer
        }

        contentView.collectionView.register(
            LoadingFooterView.self,
            forSupplementaryViewOfKind: LoadingFooterView.elementKind,
            withReuseIdentifier: String(describing: LoadingFooterView.self)
        )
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

        let ids = items.map { $0.id }

        guard let dataSource = dataSource else { return }

        // Инкрементально добавляем новые id, чтобы не перегружать UI и не ломать скролл.
        if appliedIDs.count <= ids.count, ids.starts(with: appliedIDs) {
            var snapshot = dataSource.snapshot()
            if snapshot.sectionIdentifiers.isEmpty {
                snapshot.appendSections([.news])
            }
            let newIDs = Array(ids.dropFirst(appliedIDs.count))
            if !newIDs.isEmpty {
                snapshot.appendItems(newIDs, toSection: .news)
            }
            appliedIDs = ids
            dataSource.apply(snapshot, animatingDifferences: animatingDifferences)
        } else {
            var snapshot = Snapshot()
            snapshot.appendSections([.news])
            snapshot.appendItems(ids, toSection: .news)
            appliedIDs = ids
            dataSource.apply(snapshot, animatingDifferences: animatingDifferences)
        }
    }

    private func updateLoadingFooter(isLoading: Bool) {
        // Если footer сейчас видим — обновим его без перерисовки списка.
        let visibleFooters = contentView.collectionView.visibleSupplementaryViews(ofKind: LoadingFooterView.elementKind)
        for view in visibleFooters {
            (view as? LoadingFooterView)?.setLoading(isLoading)
        }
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

// MARK: - UICollectionViewDataSourcePrefetching

extension NewsViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(_ collectionView: UICollectionView, prefetchItemsAt indexPaths: [IndexPath]) {
        guard !viewModel.isLoading, !viewModel.isLoadingMore, viewModel.hasMorePages else { return }

        let itemsCount = viewModel.items.count
        guard itemsCount > 0 else { return }

        let maxItem = indexPaths
            .filter { (NewsSection(rawValue: $0.section) ?? .news) == .news }
            .map(\.item)
            .max() ?? 0

        // Чуть заранее, чтобы не упираться в конец списка.
        let threshold = max(0, itemsCount - 5)
        guard maxItem >= threshold else { return }

        // Показать спиннер сразу (footer), а затем начать загрузку.
        updateLoadingFooter(isLoading: true)
        Task {
            await viewModel.loadNextPage()
        }
    }
}

