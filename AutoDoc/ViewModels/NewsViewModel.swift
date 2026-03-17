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

    // MARK: - Dependencies

    private let apiService: NewsAPIServicing
    private let pageSize: Int

    // MARK: - Published State

    /// Текущий список новостей (для Diffable Data Source использовать `NewsItem.id` как идентификатор).
    @Published private(set) var items: [NewsItem] = []

    /// Общее количество новостей с сервера.
    @Published private(set) var totalCount: Int = 0

    /// Идёт загрузка первой страницы.
    @Published private(set) var isLoading: Bool = false

    /// Идёт подгрузка следующей страницы (пагинация).
    @Published private(set) var isLoadingMore: Bool = false

    /// Сообщение об ошибке (nil при успехе или до первой загрузки), сбрасывается при повторной загрузке.
    @Published private(set) var errorMessage: String?

    /// Есть ли ещё страницы для подгрузки.
    var hasMorePages: Bool {
        totalCount > 0 && items.count < totalCount
    }

    // MARK: - Private State

    /// Текущая загруженная страница (0 — ещё не загружали).
    private var currentPage: Int = 0

    // MARK: - Init

    init(apiService: NewsAPIServicing? = nil, pageSize: Int = 15) {
        self.pageSize = pageSize
        if let apiService {
            self.apiService = apiService
        } else {
            // NetworkManager.shared инициализируется на главном акторе вместе с ViewModel.
            self.apiService = NewsAPIService(networkManager: NetworkManager.shared)
        }
    }

    // MARK: - Public Actions

    /// Загружает первую страницу новостей. Вызывать при появлении экрана.
    func loadFirstPage() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let (newItems, total) = try await apiService.fetchNews(page: 1, pageSize: pageSize)
            items = newItems
            totalCount = total
            currentPage = 1
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Подгружает следующую страницу. Вызывать при достижении конца списка.
    func loadNextPage() async {
        guard hasMorePages, !isLoadingMore, !isLoading else { return }
        isLoadingMore = true
        errorMessage = nil
        defer { isLoadingMore = false }

        let nextPage = currentPage + 1
        do {
            let (newItems, _) = try await apiService.fetchNews(page: nextPage, pageSize: pageSize)
            items.append(contentsOf: newItems)
            currentPage = nextPage
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Сбрасывает сообщение об ошибке.
    func clearError() {
        errorMessage = nil
    }
}
