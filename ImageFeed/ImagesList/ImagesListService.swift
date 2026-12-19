//
//  ImagesListService.swift
//  ImageFeed
//
//  Created by Yury Semenyushkin on 28.11.25.

import UIKit

protocol ImagesListServiceProtocol: AnyObject {
    var photos: [Photo] { get }
    func fetchPhotosNextPage() async throws
    func changeLike(photoId: String, isLike: Bool) async throws -> Bool
}

final class ImagesListService: ImagesListServiceProtocol {

    static let shared = ImagesListService()
    
    private let session: URLSession
    private let tokenStorage: OAuth2TokenStorage

    private init(session: URLSession = .shared, tokenStorage: OAuth2TokenStorage = .shared) {
        self.session = session
        self.tokenStorage = tokenStorage
    }
    
    private var sessionID = UUID()
    
    private var isLoading: Bool = false
    private var didReachEnd: Bool = false
    private let perPage: Int = 10
    
    private(set) var photos: [Photo] = []
    private(set) var lastLoadedPage: Int = 0

    @discardableResult
    func changeLike(photoId: String, isLike: Bool) async throws -> Bool {
        guard let url = URL(string: "https://api.unsplash.com/photos/\(photoId)/like") else {
            throw ImagesListError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = isLike ? "POST" : "DELETE"
        
        if let token = await tokenStorage.token, !token.isEmpty {
            request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        } else {
            throw ImagesListError.unauthorized
        }

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw ImagesListError.nonHTTPResponse }
            guard (200..<300).contains(http.statusCode) else {
                let body = String(data: data, encoding: .utf8)
                #if DEBUG
                if let body { print("changeLike failed: status=\(http.statusCode) body=\(body)") }
                #endif
                throw ImagesListError.badStatus(code: http.statusCode, body: body)
            }
        } catch {
            throw ImagesListError.transport(underlying: error)
        }

        await MainActor.run {
            if let index = self.photos.firstIndex(where: { $0.id == photoId }) {
                self.photos[index].isLiked = isLike
            }
        }
        return isLike
    }

    
    func fetchPhotosNextPage() async throws {
        guard !isLoading, !didReachEnd else { return }
        if let maxPages = RuntimeEnvironment.uiTestsMaxPages, lastLoadedPage >= maxPages { return }
        let currentSession = sessionID
        isLoading = true
        defer { if currentSession == sessionID { isLoading = false } }

        guard let url = URL(string: "https://api.unsplash.com/photos/random?count=\(perPage)") else {
            throw ImagesListError.invalidURL
        }
        guard let token = await tokenStorage.token, !token.isEmpty else {
            throw ImagesListError.unauthorized
        }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await session.data(for: request)
        guard currentSession == sessionID else { throw CancellationError() }
        guard let http = response as? HTTPURLResponse else { throw ImagesListError.nonHTTPResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw ImagesListError.badStatus(code: http.statusCode, body: nil)
        }

        let decoder = JSONDecoder.snakeCase()
        decoder.dateDecodingStrategy = .iso8601
        let results = try decoder.decode([PhotoResult].self, from: data)
        var seen = Set(photos.map(\.id))
        let newPhotos = results.compactMap { item -> Photo? in
            guard let id = item.id, !id.isEmpty,
                  let regular = item.urls.regular ?? item.urls.thumb,
                  seen.insert(id).inserted else { return nil }
            return Photo(
                id: id, width: item.width ?? 0, height: item.height ?? 0,
                createdAt: item.createdAt, welcomeDescription: item.description,
                thumbImageURL: item.urls.thumb, regularImageURL: regular,
                largeImageURL: item.urls.full, isLiked: item.likedByUser ?? false
            )
        }
        didReachEnd = results.isEmpty && !photos.isEmpty
        if newPhotos.isEmpty && !didReachEnd { throw URLError(.resourceUnavailable) }
        photos.append(contentsOf: newPhotos)
        lastLoadedPage += 1
    }

    func reset() {
        sessionID = UUID()
        photos.removeAll()
        lastLoadedPage = 0
        isLoading = false
        didReachEnd = false
    }
}

// Preview likes live only for the lifetime of this sheet.
final class PreviewImagesListService: ImagesListServiceProtocol {
    private(set) var photos: [Photo] = (0..<20).compactMap { index in
        let name = String(index)
        guard let image = UIImage(named: name) else { return nil }
        return Photo(
            id: name, width: Int(image.size.width), height: Int(image.size.height),
            createdAt: nil, welcomeDescription: nil, thumbImageURL: nil,
            regularImageURL: nil, largeImageURL: nil, isLiked: false, assetName: name
        )
    }

    func fetchPhotosNextPage() async throws {}

    func changeLike(photoId: String, isLike: Bool) async throws -> Bool {
        guard let index = photos.firstIndex(where: { $0.id == photoId }) else {
            throw URLError(.resourceUnavailable)
        }
        photos[index].isLiked = isLike
        return isLike
    }
}
