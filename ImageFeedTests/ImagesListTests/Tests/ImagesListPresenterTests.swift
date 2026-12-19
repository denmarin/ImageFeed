@testable import ImageFeed
import XCTest



@MainActor
final class ImagesListPresenterTests: XCTestCase {

    func testFailedPageCanBeRetried() async {
        let service = ImagesListServiceFake()
        service.fetchError = URLError(.notConnectedToInternet)
        let presenter = ImagesListPresenter(imagesListService: service, hud: NoOpHUD())
        let view = ImagesListViewSpy()
        presenter.view = view
        let offered = expectation(description: "Retry is offered")
        var retry: (() -> Void)?
        view.onRetry = { action in
            retry = action
            offered.fulfill()
        }
        presenter.viewDidLoad()
        await fulfillment(of: [offered], timeout: 2)
        service.fetchError = nil
        let loaded = expectation(description: "Retry completed")
        view.onReload = { loaded.fulfill() }
        retry?()
        await fulfillment(of: [loaded], timeout: 2)
        XCTAssertTrue(service.fetchNextPageCalled)
    }

    func testDidTapLikeCallsServiceAndReenablesButtonOnSuccess() async {
        // Given
        let service = ImagesListServiceFake()
        service.photos = [Photo(id: "1", width: 10, height: 10, createdAt: nil, welcomeDescription: nil, thumbImageURL: nil, regularImageURL: nil, largeImageURL: nil, isLiked: false)]
        let presenter = ImagesListPresenter(imagesListService: service, hud: NoOpHUD())
        let view = ImagesListViewSpy()
        presenter.view = view

        let exp = expectation(description: "Like re-enabled")
        view.onSetLikeEnabled = { enabled, _ in
            if enabled { exp.fulfill() }
        }

        // When
        presenter.didTapLike(at: IndexPath(row: 0, section: 0))

        // Then
        await fulfillment(of: [exp], timeout: 2.0)
        XCTAssertEqual(view.liked, true)
        XCTAssertEqual(service.changeLikeCalls.count, 1)
        XCTAssertTrue(view.setLikeEnabledCalls.contains(where: { $0.enabled == true }))
    }
}
