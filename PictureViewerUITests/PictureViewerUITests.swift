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
        XCTAssertTrue(app.staticTexts["我的文件夹"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testFolderLibraryOpensSavedFolder() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demo-library"]
        app.launch()

        let folder = app.buttons.matching(identifier: "folder-PictureViewerDemo").firstMatch
        XCTAssertTrue(folder.waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["add-folder-tile"].exists)
        XCTAssertTrue(app.staticTexts["我的文件夹"].exists)

        folder.tap()

        XCTAssertTrue(app.staticTexts["1 / 4"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["01-Sunrise.png"].exists)

        app.buttons["关闭"].tap()
        XCTAssertTrue(app.staticTexts["我的文件夹"].waitForExistence(timeout: 5))
        XCTAssertTrue(
            app.buttons.matching(identifier: "folder-PictureViewerDemo").firstMatch
                .waitForExistence(timeout: 5)
        )
    }
}
