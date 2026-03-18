//
//  NewsViewController.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import UIKit
import Combine

final class NewsViewController: UIViewController {

    typealias ItemID = Int
    typealias DataSource = UICollectionViewDiffableDataSource<NewsSection, ItemID>
    typealias Snapshot = NSDiffableDataSourceSnapshot<NewsSection, ItemID>

    private let viewModel: NewsViewModel
    private var cancellables: Set<AnyCancellable> = []
    private let contentView = NewsView()

    private var dataSource: DataSource?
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
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task { await viewModel.loadFirstPage() }
    }

    // MARK: - Trait / Layout

    private func configureTraitChanges() {
        if #available(iOS 17.0, *) {
            horizontalSizeClassTraitRegistration = registerForTraitChanges(
                [UITraitHorizontalSizeClass.self]
            ) { [weak self] (_: NewsViewController, _: UITraitCollection) in
                self?.contentView.collectionView.collectionViewLayout.invalidateLayout()
            } as AnyObject
        }
    }

    @available(iOS, deprecated: 17.0, message: "Use registerForTraitChanges(_:handler:) instead.")
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if #unavailable(iOS 17.0) {
            if previousTraitCollection?.horizontalSizeClass != traitCollection.horizontalSizeClass {
                contentView.collectionView.collectionViewLayout.invalidateLayout()
            }
        }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate { [weak self] _ in
            self?.contentView.collectionView.collectionViewLayout.invalidateLayout()
        }
    }

    // MARK: - Bindings

    private func bindViewModel() {
        // Список новостей → инкрементальный snapshot
        viewModel.$items
            .receive(on: DispatchQueue.main)
            .sink { [weak self] items in
                self?.applySnapshot(items: items)
            }
            .store(in: &cancellables)

        // Раскрытые ячейки → reconfigure только изменённый элемент
        viewModel.$expandedIDs
            .receive(on: DispatchQueue.main)
            .sink { [weak self] expandedIDs in
                self?.reconfigureExpandedItems(expandedIDs: expandedIDs)
            }
            .store(in: &cancellables)

        // Полноэкранный лоадер первой загрузки
        viewModel.$showInitialLoading
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] show in
                self?.contentView.setInitialLoadingVisible(show)
            }
            .store(in: &cancellables)

        // Спиннер в футере пагинации
        viewModel.$isLoadingMore
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isLoadingMore in
                self?.updateLoadingFooter(isLoading: isLoadingMore)
            }
            .store(in: &cancellables)
    }

    // MARK: - DataSource

    private func configureDataSource() {
        let cellRegistration = UICollectionView.CellRegistration<NewsCell, ItemID> { [weak self] cell, _, id in
            guard let self, let item = self.viewModel.itemsByID[id] else { return }

            cell.delegate = self
            cell.configure(
                with: item,
                isExpanded: self.viewModel.expandedIDs.contains(id),
                dateFormatter: self.viewModel.dateFormatter
            )
        }

        dataSource = DataSource(collectionView: contentView.collectionView) { collectionView, indexPath, id in
            collectionView.dequeueConfiguredReusableCell(using: cellRegistration, for: indexPath, item: id)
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

    // MARK: - Snapshot

    private func applySnapshot(items: [NewsItem]) {
        guard let dataSource else { return }

        let ids = items.map(\.id)

        var snapshot: Snapshot

        // Инкрементально добавляем новые id — не ломаем скролл и не перегружаем UI.
        if appliedIDs.count <= ids.count, ids.starts(with: appliedIDs) {
            snapshot = dataSource.snapshot()
            if snapshot.sectionIdentifiers.isEmpty {
                snapshot.appendSections([.news])
            }
            let newIDs = Array(ids.dropFirst(appliedIDs.count))
            if !newIDs.isEmpty {
                snapshot.appendItems(newIDs, toSection: .news)
            }
        } else {
            snapshot = Snapshot()
            snapshot.appendSections([.news])
            snapshot.appendItems(ids, toSection: .news)
        }

        appliedIDs = ids
        dataSource.apply(snapshot, animatingDifferences: true)
    }

    private func reconfigureExpandedItems(expandedIDs: Set<ItemID>) {
        guard var snapshot = dataSource?.snapshot() else { return }
        
        let itemsToReconfigure = snapshot.itemIdentifiers.filter { expandedIDs.contains($0) }
        
        guard !itemsToReconfigure.isEmpty else { return }
        
        snapshot.reconfigureItems(itemsToReconfigure)
        dataSource?.apply(snapshot, animatingDifferences: false)
    }

    private func updateLoadingFooter(isLoading: Bool) {
        contentView.collectionView
            .visibleSupplementaryViews(ofKind: LoadingFooterView.elementKind)
            .compactMap { $0 as? LoadingFooterView }
            .forEach { $0.setLoading(isLoading) }
    }
}

// MARK: - NewsCellDelegate

extension NewsViewController: NewsCellDelegate {
    func newsCellDidTapReadMore(_ cell: NewsCell) {
        guard
            let indexPath = contentView.collectionView.indexPath(for: cell),
            let itemID = dataSource?.itemIdentifier(for: indexPath)
        else { return }

        viewModel.expandItem(id: itemID)
    }
}

// MARK: - UICollectionViewDataSourcePrefetching

extension NewsViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(_ collectionView: UICollectionView, prefetchItemsAt indexPaths: [IndexPath]) {
        let maxItem = indexPaths
            .filter { (NewsSection(rawValue: $0.section) ?? .news) == .news }
            .map(\.item)
            .max() ?? 0

        guard viewModel.shouldTriggerNextPage(for: maxItem) else { return }

        updateLoadingFooter(isLoading: true)
        Task { await viewModel.loadNextPage() }
    }
}
