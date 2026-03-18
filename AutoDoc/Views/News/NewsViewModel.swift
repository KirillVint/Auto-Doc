//
//  NewsViewModel.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import Foundation
import Combine

/// ViewModel новостной ленты: загрузка по страницам, состояние списка и ошибок.
@MainActor
final class NewsViewModel {

    typealias ItemID = Int

    // MARK: - Dependencies

    private let apiService: NewsAPIServicing
    private let pageSize: Int

    // MARK: - Published State

    /// Текущий список новостей.
    @Published private(set) var items: [NewsItem] = []

    /// Словарь для O(1) доступа к элементу по id.
    @Published private(set) var itemsByID: [ItemID: NewsItem] = [:]

    /// ID раскрытых ячеек.
    @Published private(set) var expandedIDs: Set<ItemID> = []

    /// Показывать ли полноэкранный лоадер (первая загрузка, список ещё пуст).
    @Published private(set) var showInitialLoading: Bool = false

    /// Идёт подгрузка следующей страницы (пагинация).
    @Published private(set) var isLoadingMore: Bool = false

    /// Сообщение об ошибке (nil при успехе или до первой загрузки).
    @Published private(set) var errorMessage: String?

    // MARK: - Formatters

    let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter
    }()

    // MARK: - Private State

    private var totalCount: Int = 0
    private var currentPage: Int = 0
    private var isLoading: Bool = false

    private var hasMorePages: Bool {
        totalCount > 0 && items.count < totalCount
    }

    // MARK: - Init

    init(pageSize: Int = 15) {
        self.pageSize = pageSize
        self.apiService = NewsAPIService(networkManager: NetworkManager())
    }

    // MARK: - Public Actions

    /// Загружает первую страницу. Безопасно вызывать повторно — повторные вызовы игнорируются.
    func loadFirstPage() async {
        guard !isLoading else { return }
        isLoading = true
        showInitialLoading = items.isEmpty
        defer {
            isLoading = false
            showInitialLoading = false
        }

        await fetchPage(page: 1, isFirstPage: true)
    }

    /// Подгружает следующую страницу. Вызывать при достижении конца списка.
    func loadNextPage() async {
        guard hasMorePages, !isLoadingMore, !isLoading else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        await fetchPage(page: currentPage + 1, isFirstPage: false)
    }

    /// Раскрывает ячейку с указанным id. Повторный вызов — no-op.
    func expandItem(id: ItemID) {
        guard !expandedIDs.contains(id) else { return }
        expandedIDs.insert(id)
    }

    /// Нужно ли инициировать загрузку следующей страницы при достижении элемента с указанным индексом.
    func shouldTriggerNextPage(for maxVisibleIndex: Int) -> Bool {
        guard hasMorePages, !isLoadingMore, !isLoading else { return false }
        guard !items.isEmpty else { return false }
        let threshold = max(0, items.count - 5)
        return maxVisibleIndex >= threshold
    }

    // MARK: - Private Helpers

    private func fetchPage(page: Int, isFirstPage: Bool) async {
        errorMessage = nil
        do {
            let dto = try await apiService.fetchNews(page: page, pageSize: pageSize)
            let mapped = map(dto: dto)
            totalCount = mapped.totalCount
            if isFirstPage {
                items = mapped.items
            } else {
                items.append(contentsOf: mapped.items)
            }
            // Обновляем вспомогательные структуры синхронно после изменения items.
            itemsByID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
            currentPage = page
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private extension NewsViewModel {

    func map(dto: NewsResponseDTO) -> (items: [NewsItem], totalCount: Int) {
        let items = dto.news.compactMap(map(dto:))
        return (items: items, totalCount: dto.totalCount)
    }

    func map(dto: NewsArticleDTO) -> NewsItem? {
        guard let fullURL = URL(string: dto.fullUrl) else {
            return nil
        }

        let imageURL = dto.titleImageUrl.flatMap(URL.init(string:))
        let date = Self.apiDateFormatter.date(from: dto.publishedDate) ?? Date.distantPast

        return NewsItem(
            id: dto.id,
            title: dto.title,
            description: dto.description,
            publishedDate: date,
            fullUrl: fullURL,
            titleImageUrl: imageURL,
            categoryType: dto.categoryType
        )
    }
}
