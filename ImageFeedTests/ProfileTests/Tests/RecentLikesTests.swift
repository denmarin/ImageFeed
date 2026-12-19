@testable import ImageFeed
import XCTest

@MainActor
final class RecentLikesTests: XCTestCase {
    func testRecentLikesAreOrderedUniqueAndScopedToAccount() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let history = RecentLikes(username: "one", defaults: defaults)
        let photos = PreviewImagesListService().photos
        guard photos.count >= 13 else { return XCTFail("Missing preview photos") }
        for photo in photos.prefix(13) { history.update(photo, isLiked: true) }
        XCTAssertEqual(history.photos.map(\.id), photos[1...12].reversed().map(\.id))
        history.update(photos[5], isLiked: true)
        history.update(photos[12], isLiked: false)

        let restored = RecentLikes(username: "one", defaults: defaults)
        XCTAssertEqual(restored.photos.first?.id, photos[5].id)
        XCTAssertEqual(restored.photos.count, 11)
        XCTAssertFalse(restored.photos.contains { $0.id == photos[12].id })
        XCTAssertTrue(RecentLikes(username: "two", defaults: defaults).photos.isEmpty)
        XCTAssertTrue(RecentLikes(defaults: defaults).photos.isEmpty)
    }

    func testPreviewOnlyShowsCurrentSessionAndRespondsToChanges() throws {
        let history = RecentLikes()
        let photo = try XCTUnwrap(PreviewImagesListService().photos.first)
        let presenter = ProfilePresenter(recentLikes: history, isPreview: true)
        let view = ProfileViewSpy()
        presenter.view = view
        presenter.viewDidLoad()
        XCTAssertTrue(view.photos.isEmpty)
        history.update(photo, isLiked: true)
        XCTAssertEqual(view.photos.map(\.id), [photo.id])
        XCTAssertTrue(RecentLikes().photos.isEmpty)
        history.update(photo, isLiked: false)
        XCTAssertTrue(view.photos.isEmpty)
    }

    func testFailedLikeDoesNotAppearInProfile() async throws {
        let history = RecentLikes()
        let service = ImagesListServiceFake()
        service.photos = [try XCTUnwrap(PreviewImagesListService().photos.first)]
        service.changeLikeResult = .failure(URLError(.notConnectedToInternet))
        let presenter = ImagesListPresenter(imagesListService: service, hud: NoOpHUD(), recentLikes: history)
        let view = ImagesListViewSpy()
        presenter.view = view
        let finished = expectation(description: "Request completed")
        view.onSetLikeEnabled = { enabled, _ in if enabled { finished.fulfill() } }
        presenter.didTapLike(at: IndexPath(row: 0, section: 0))
        await fulfillment(of: [finished], timeout: 2)
        XCTAssertEqual(view.shownErrors.count, 1)
        XCTAssertTrue(history.photos.isEmpty)
    }
}
