//
//  NewsResponse.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import Foundation

// MARK: - Response

/// Корневой ответ `GET .../api/news/{page}/{pageSize}`.
struct NewsResponseDTO: Codable, Sendable {
    let news: [NewsArticleDTO]
    let totalCount: Int
}

// MARK: - Article DTO

struct NewsArticleDTO: Codable, Sendable {
    let id: Int
    let title: String
    let description: String
    let publishedDate: String
    let url: String
    let fullUrl: String
    let titleImageUrl: String?
    let categoryType: String
}

// MARK: - Mapping to domain

extension NewsResponseDTO {

    /// Преобразование DTO ответа в доменную модель.
    ///
    /// Невалидные элементы (например, с некорректным `fullUrl`) отфильтровываются.
    func toDomain() -> (items: [NewsItem], totalCount: Int) {
        let items = news.compactMap { $0.toDomain() }
        return (items: items, totalCount: totalCount)
    }
}

private extension NewsArticleDTO {

    /// Локальный форматтер для парсинга `publishedDate` из API (`yyyy-MM-dd'T'HH:mm:ss`).
    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter
    }()

    /// Преобразование одного элемента DTO в доменную модель.
    func toDomain() -> NewsItem? {
        guard let fullURL = URL(string: fullUrl) else {
            return nil
        }

        let imageURL = titleImageUrl.flatMap { URL(string: $0) }

        let date = Self.dateFormatter.date(from: publishedDate) ?? Date.distantPast

        return NewsItem(
            id: id,
            title: title,
            description: description,
            publishedDate: date,
            fullUrl: fullURL,
            titleImageUrl: imageURL,
            categoryType: categoryType
        )
    }
}

