//
//  ImageFeedUITests.swift
//
//  Created by Yury Semenyushkin on 03.10.25.
//

import XCTest

final class Image_FeedUITests: XCTestCase {
	private let app = XCUIApplication()
	
	override func setUpWithError() throws {
        continueAfterFailure = false
        // Limit pages to 1 for UI tests to avoid excessive pagination
        app.launchArguments.append("UITESTING")
        app.launchEnvironment["UITESTS_MAX_PAGES"] = "1"
        app.launch()
	}
	
	@MainActor
	func testPreviewFeed() {
		let preview = app.buttons["PreviewFeed"]
		XCTAssertTrue(preview.waitForExistence(timeout: 5))
		preview.tap()
		let first = app.tables.cells.firstMatch
		XCTAssertTrue(first.waitForExistence(timeout: 5))
		let like = first.buttons["likeButton"]
		XCTAssertFalse(like.isSelected)
		like.tap()
		XCTAssertTrue(like.isSelected)
		first.tap()
		XCTAssertTrue(app.scrollViews.images.firstMatch.waitForExistence(timeout: 5))
	}

	@MainActor
	func testPreviewProfileLikes() {
		let preview = app.buttons["PreviewFeed"]
		XCTAssertTrue(preview.waitForExistence(timeout: 5))
		preview.tap()
		let profile = app.tabBars.buttons["profileTab"]
		XCTAssertTrue(profile.waitForExistence(timeout: 5))
		profile.tap()
		let openFeed = app.buttons["openFeed"]
		XCTAssertTrue(openFeed.waitForExistence(timeout: 3))
		openFeed.tap()

		let first = app.tables.cells.firstMatch.buttons["likeButton"]
		first.tap()
		profile.tap()
		let liked = app.buttons["likedPhoto.0"]
		XCTAssertTrue(liked.waitForExistence(timeout: 3))
		liked.tap()
		let back = app.buttons["navBackButton"]
		XCTAssertTrue(back.waitForExistence(timeout: 3))
		back.tap()
		app.tabBars.buttons["feedTab"].tap()
		first.tap()
		profile.tap()
		XCTAssertTrue(openFeed.waitForExistence(timeout: 3))
		XCTAssertFalse(liked.exists)
	}

	@MainActor
	func testSignInWebViewOpens() throws {
		let login = app.buttons["Authenticate"]
		XCTAssertTrue(login.waitForExistence(timeout: 5))
		try XCTSkipUnless(login.isEnabled, "Requires a configured Unsplash client")
		login.tap()
		XCTAssertTrue(app.webViews["authWebView"].waitForExistence(timeout: 8))
	}

	@MainActor
	func testProfileGalleryLayout() {
		let preview = app.buttons["PreviewFeed"]
		XCTAssertTrue(preview.waitForExistence(timeout: 5))
		preview.tap()
		let feed = app.tables.firstMatch
		XCTAssertTrue(feed.waitForExistence(timeout: 5))
		var likes = 0
		for _ in 0..<9 {
			for button in feed.buttons.matching(identifier: "likeButton").allElementsBoundByIndex where button.isHittable && !button.isSelected {
				button.tap()
				XCTAssertTrue(button.isSelected)
				likes += 1
				if likes == 9 { break }
			}
			if likes == 9 { break }
			feed.swipeUp(velocity: .slow)
		}
		app.tabBars.buttons["profileTab"].tap()
		let thumbnails = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'likedPhoto.'"))
		XCTAssertTrue(thumbnails.firstMatch.waitForExistence(timeout: 3))
		XCTAssertEqual(thumbnails.count, likes)
		XCTAssertGreaterThanOrEqual(likes, 3)
	}

	func testAuth() throws {
		app.buttons["Authenticate"].tap()
		
		let webView = app.webViews["authWebView"]
		
		XCTAssertTrue(webView.waitForExistence(timeout: 5))

		let loginTextField = webView.descendants(matching: .textField).element
		XCTAssertTrue(loginTextField.waitForExistence(timeout: 10))
		
		loginTextField.tap()
		sleep(5)
		loginTextField.typeText("<email>")
		sleep(3)
		if app.toolbars.buttons["Done"].exists {app.toolbars.buttons["Done"].tap()}
		
		let passwordTextField = webView.descendants(matching: .secureTextField).element
		XCTAssertTrue(passwordTextField.waitForExistence(timeout: 5))
		
		passwordTextField.tap()
		sleep(5)
		passwordTextField.typeText("<password>")
		sleep(3)
		if app.toolbars.buttons["Done"].exists {app.toolbars.buttons["Done"].tap()}
		
		webView.buttons["Login"].tap()
		
		let tablesQuery = app.tables
		let cell = tablesQuery.children(matching: .cell).element(boundBy: 0)
		
		XCTAssertTrue(cell.waitForExistence(timeout: 5))
	}

	func testFeed() throws {
		let tablesQuery = app.tables
		
		let cell = tablesQuery.children(matching: .cell).element(boundBy: 0)
		cell.swipeUp()
		
		sleep(2)
		
		let cellToLike = tablesQuery.children(matching: .cell).element(boundBy: 1)
		
		cellToLike.buttons["likeButton"].tap()
		cellToLike.buttons["likeButton"].tap()
		
		sleep(2)
		
		cellToLike.tap()
		
		sleep(2)
		
		let image = app.scrollViews.images.element(boundBy: 0)
		image.pinch(withScale: 3, velocity: 1)
		image.pinch(withScale: 0.5, velocity: -1)
		
		let navBackButtonWhiteButton = app.buttons["navBackButton"]
		navBackButtonWhiteButton.tap()
	}

	func testProfile() throws {
		let element = app.tabBars.buttons.element(boundBy: 1)
		XCTAssertTrue(element.waitForExistence(timeout: 5))
		element.tap()
	   
		XCTAssertTrue(app.staticTexts["profileNameLabel"].exists)
		XCTAssertTrue(app.staticTexts["profileUsernameLabel"].exists)
		
		app.buttons["profileLogoutButton"].tap()
		
		let logoutAlert = app.alerts["logoutAlert"]
		XCTAssertTrue(logoutAlert.waitForExistence(timeout: 5))
		let yesButton = logoutAlert.buttons.matching(identifier: "logoutAlertYesButton").firstMatch
		XCTAssertTrue(yesButton.exists)
		yesButton.tap()
	}
}


