import XCTest

final class PictureViewerUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPagingGridAndClose() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demo-reader"]
        app.launch()

        XCTAssertTrue(app.staticTexts["1 / 4"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["01-Sunrise.png"].exists)

        app.buttons["下一张"].tap()
        XCTAssertTrue(app.staticTexts["2 / 4"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["02-Tides.png"].waitForExistence(timeout: 5))

        app.swipeLeft()
        XCTAssertTrue(app.staticTexts["3 / 4"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["03-Valley.png"].waitForExistence(timeout: 5))

        app.buttons["全部图片"].tap()
        XCTAssertTrue(app.navigationBars["全部图片"].waitForExistence(timeout: 5))
        app.buttons["完成"].tap()

        XCTAssertTrue(app.staticTexts["3 / 4"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
        XCTAssertTrue(app.staticTexts["PICTURE VIEWER"].waitForExistence(timeout: 5))
    }
}
