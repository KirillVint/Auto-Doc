//
//  ImageCache.swift
//  AutoDoc
//

import Foundation
import UIKit

/// Протокол сервиса кэширования изображений.
protocol ImageCaching: AnyObject {
    func image(for url: URL) async throws -> UIImage?
}

/// In-memory кэш изображений на NSCache, загрузка через URLSession.
final class ImageCache: ImageCaching {

    static let shared = ImageCache()

    private let memoryCache = NSCache<NSURL, UIImage>()
    private let urlSession: URLSession

    init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
        memoryCache.countLimit = 200
    }

    func image(for url: URL) async throws -> UIImage? {
        let key = url as NSURL

        if let cached = memoryCache.object(forKey: key) {
            return cached
        }

        let (data, _) = try await urlSession.data(from: url)

        guard let image = UIImage(data: data) else {
            return nil
        }

        memoryCache.setObject(image, forKey: key)
        return image
    }
}
