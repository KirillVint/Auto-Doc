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

