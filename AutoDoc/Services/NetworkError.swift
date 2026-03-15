//
//  NetworkError.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import Foundation

/// Ошибки сетевого слоя.
enum NetworkError: Error {
    /// Некорректный URL.
    case invalidURL(String)

    /// Ошибка транспортного уровня.
    case transport(Error)

    /// Ответ сервера с некорректным форматом.
    case invalidResponse

    /// Неподходящий HTTP статус.
    case badStatusCode(Int)

    /// Ошибка декодирования JSON.
    case decoding(Error)
}

