import Combine
import Foundation

/// One history per signed-in account. A preview has no storage key.
final class RecentLikes {
    @Published private(set) var photos: [Photo] = []
    private let defaults: UserDefaults
    private let key: String?
    private let limit = 12

    init(username: String? = nil, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        key = username.flatMap { $0.isEmpty ? nil : "recentLikes.\($0)" }
        if let key, let data = defaults.data(forKey: key),
           let saved = try? JSONDecoder().decode([Photo].self, from: data) {
            photos = Array(saved.prefix(limit))
        }
    }

    func update(_ photo: Photo, isLiked: Bool) {
        var updated = photos.filter { $0.id != photo.id }
        if isLiked {
            var liked = photo
            liked.isLiked = true
            updated.insert(liked, at: 0)
        }
        photos = Array(updated.prefix(limit))
        if let key, let data = try? JSONEncoder().encode(photos) {
            defaults.set(data, forKey: key)
        }
    }
}
