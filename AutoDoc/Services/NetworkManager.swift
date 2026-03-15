//
//  NetworkManager.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин
//

import Foundation

/// Протокол универсального сетевого клиента.
protocol NetworkManaging {
    func request<T: Decodable>(_ request: URLRequest) async throws -> T
}

/// Универсальный клиент поверх URLSession.
final class NetworkManager: NetworkManaging {

    static let shared = NetworkManager()

    private let session: URLSession
    private let decoder: JSONDecoder

    init(session: URLSession = .shared,
         decoder: JSONDecoder = JSONDecoder()) {
        self.session = session
        self.decoder = decoder
    }

    /// Выполняет сетевой запрос и декодирует ответ в указанный тип.
    func request<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw NetworkError.badStatusCode(httpResponse.statusCode)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw NetworkError.decoding(error)
        }
    }
}


