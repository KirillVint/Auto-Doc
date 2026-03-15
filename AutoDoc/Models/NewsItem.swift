//
//  NewsItem.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import Foundation

/// Доменная модель элемента новостной ленты для экранов и ViewModel.
struct NewsItem: Identifiable, Hashable, Sendable {

    /// Уникальный идентификатор новости в каталоге API (стабильный ключ для списков и diffable data source).
    let id: Int

    /// Заголовок новости для отображения в карточке и списке.
    let title: String

    /// Полный текст анонса/описания, показывается при раскрытии карточки.
    let description: String

    /// Дата публикации на стороне сервера, для отображения и сортировки.
    let publishedDate: Date

    /// Абсолютная ссылка на страницу новости на сайте (открытие в браузере / WebView).
    let fullUrl: URL

    /// URL обложки новости (`titleImageUrl` в API), `nil`, если изображения нет.
    let titleImageUrl: URL?

    /// Тип новости в терминах API.
    let categoryType: String
}
