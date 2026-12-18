import XCTest

final class ChiaCalculatorUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.textFields["plots.field"].waitForExistence(timeout: 20))
        return app
    }

    private func assertHeroHasTopSpacing(in app: XCUIApplication) {
        let hero = app.descendants(matching: .any)["layout.hero"]
        let scrollView = app.scrollViews.firstMatch
        XCTAssertTrue(hero.waitForExistence(timeout: 10), "Hero card should be visible")
        XCTAssertTrue(scrollView.exists, "Main content should be scrollable")
        XCTAssertGreaterThanOrEqual(
            hero.frame.minY,
            scrollView.frame.minY + 20,
            "Hero card should have 20 points of spacing below the scroll view's safe area"
        )
    }

    func testHeroHasTopSpacingInCurrentPose() {
        let app = launchApp()
        assertHeroHasTopSpacing(in: app)
    }

    func testWideLayoutPlacesResultsBesideInputs() throws {
        let app = launchApp()
        let input = app.staticTexts["layout.input"]
        let network = app.staticTexts["layout.network"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        XCTAssertTrue(network.waitForExistence(timeout: 10))
        try XCTSkipUnless(network.frame.minX > input.frame.maxX, "Requires a two-column layout")
        assertHeroHasTopSpacing(in: app)
        XCTAssertGreaterThan(network.frame.minX, input.frame.maxX)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Duo open layout"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testCompactLayoutStacksResultsBelowInputs() throws {
        let app = launchApp()
        let input = app.staticTexts["layout.input"]
        let network = app.staticTexts["layout.network"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        XCTAssertTrue(network.waitForExistence(timeout: 10))
        try XCTSkipUnless(network.frame.minY > input.frame.maxY, "Requires a stacked layout")
        assertHeroHasTopSpacing(in: app)
        XCTAssertGreaterThan(network.frame.minY, input.frame.maxY)
    }

    func testExpectedTimeResultStaysOnSingleRow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(es)", "-AppleLocale", "es_ES"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["results.expectedTime"].waitForExistence(timeout: 20))
        let expectedTimeRow = app.descendants(matching: .any)["results.expectedTime"]
        XCTAssertLessThan(expectedTimeRow.frame.height, 30, "Expected time label and value should remain on one line")
    }

    func testPlotControlsRemainUsableAfterRotation() {
        let app = launchApp()
        let field = app.textFields["plots.field"]
        app.buttons["plots.increase"].tap()
        XCTAssertEqual(field.value as? String, "20")

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertEqual(field.value as? String, "20")
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Duo landscape"
        attachment.lifetime = .keepAlways
        add(attachment)

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertEqual(field.value as? String, "20")
        app.buttons["plots.decrease"].tap()
        XCTAssertEqual(field.value as? String, "10")
    }

    func testCaptureLocalizedListingScreenshots() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURE_LISTING"] == "1", "Run explicitly to capture listing assets")
        let locales = [("es", "es_ES", "es-ES"), ("ca", "ca_ES", "ca"),
                       ("en", "en_GB", "en-GB"), ("fr", "fr_FR", "fr-FR"),
                       ("de", "de_DE", "de-DE")]
        for (language, region, tag) in locales {
            let app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", region]
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["data.updated"].waitForExistence(timeout: 35))
            let expectedTimeRow = app.descendants(matching: .any)["results.expectedTime"]
            XCTAssertTrue(expectedTimeRow.waitForExistence(timeout: 10), "Expected time result missing for \(tag)")
            XCTAssertLessThan(expectedTimeRow.frame.height, 30, "Expected time label and value should remain on one line for \(tag)")
            let overview = XCTAttachment(screenshot: app.screenshot())
            overview.name = "\(tag)-01-overview"
            overview.lifetime = .keepAlways
            add(overview)
            let resultsScrollView = app.scrollViews.firstMatch
            resultsScrollView.swipeUp()
            for _ in 0..<3 where !expectedTimeRow.isHittable {
                resultsScrollView.swipeUp()
            }
            XCTAssertTrue(expectedTimeRow.isHittable, "Expected time result should be visible in the results capture for \(tag)")
            let results = XCTAttachment(screenshot: app.screenshot())
            results.name = "\(tag)-02-results"
            results.lifetime = .keepAlways
            add(results)
            app.terminate()
        }
    }

    func testSliderAndTextFieldStaySynchronized() {
        let app = launchApp()
        let slider = app.sliders["plots.slider"]
        XCTAssertTrue(slider.exists)
        slider.adjust(toNormalizedSliderPosition: 0.6)
        let field = app.textFields["plots.field"]
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "42")
        let done = app.buttons["keyboard.done"]
        if done.exists { done.tap() }
        XCTAssertEqual(field.value as? String, "42")
        let value = slider.value as? String
        XCTAssertNotNil(value)
        XCTAssertNotEqual(value, "60%")
    }

    func testSliderSupportsThePlotFieldMaximum() {
        let app = launchApp()
        let field = app.textFields["plots.field"]
        let slider = app.sliders["plots.slider"]
        let thumb = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5))
        thumb.press(forDuration: 0.1, thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)))
        let nearMaximumCount = Int(field.value as? String ?? "") ?? 0
        XCTAssertEqual(nearMaximumCount, 10_000_000)

        let maximumThumb = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5))
        maximumThumb.press(forDuration: 0.1, thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
        let updatedCount = Int(field.value as? String ?? "") ?? 0
        XCTAssertGreaterThan(updatedCount, 200_000)
        XCTAssertLessThan(updatedCount, 10_000_000)
    }
}
