//
//  NewsAPIService.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import Foundation

/// Протокол сервиса новостей.
protocol NewsAPIServicing {
    func fetchNews(
        page: Int,
        pageSize: Int
    ) async throws -> NewsResponseDTO
}

/// Сервис загрузки новостей AutoDoc через публичное API.
struct NewsAPIService: NewsAPIServicing {

    // MARK: - Configuration

    private let baseURLString = "https://webapi.autodoc.ru/api/news/1/15"
    private let networkManager: NetworkManaging

    init(networkManager: NetworkManaging) {
        self.networkManager = networkManager
    }

    // MARK: - Public API

    /// - Parameters:
    ///   - page: Номер страницы (начиная с 1).
    ///   - pageSize: Количество элементов на странице.
    /// - Returns: Кортеж массива доменных моделей и общего количества новостей.
    func fetchNews(
        page: Int,
        pageSize: Int
    ) async throws -> NewsResponseDTO {
        guard page > 0, pageSize > 0 else {
            throw NetworkError.invalidURL("Page and pageSize must be positive. page=\(page), pageSize=\(pageSize)")
        }

        guard let baseURL = URL(string: baseURLString) else {
            throw NetworkError.invalidURL("Invalid base URL: \(baseURLString)")
        }

        let path = "/api/news/\(page)/\(pageSize)"
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw NetworkError.invalidURL(baseURL.absoluteString + path)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let dto: NewsResponseDTO = try await networkManager.request(request)
        return dto
    }
}


