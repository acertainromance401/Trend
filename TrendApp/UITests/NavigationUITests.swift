import XCTest
import UIKit

@MainActor
final class NavigationUITests: XCTestCase {
    private func launch(language: String = "ko", input: Bool = false, dark: Bool = false, largeText: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [input ? "-uiInputScreenshotMode" : "-uiScreenshotMode", "-uiScreenshotLocale", ["ko", "en", "ja"].contains(language) ? language : "en", "-AppleLanguages", "(\(language))", "-AppleLocale", language == "ar" ? "ar_SA" : "\(language)_KR"]
        if largeText { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launch()
        XCUIDevice.shared.appearance = dark ? .dark : .light
        return app
    }

    private func capture(_ app: XCUIApplication, name: String) {
        // iPhone 호환 모드의 app.screenshot()은 iPad 전체 화면의 일부만 잘라 반환할 수 있다.
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func mainScrollView(in app: XCUIApplication) -> XCUIElement {
        // 키보드 자동완성 줄도 ScrollView이므로 firstMatch를 그대로 사용하지 않는다.
        app.scrollViews.allElementsBoundByIndex.max { $0.frame.height < $1.frame.height } ?? app.scrollViews.firstMatch
    }

    private func scrollableViewport(in app: XCUIApplication) -> CGRect {
        let viewport = mainScrollView(in: app).frame
        let statusBar = app.statusBars.firstMatch
        let top = statusBar.exists ? max(viewport.minY, statusBar.frame.maxY) : viewport.minY
        let dock = app.buttons["tab.history"]
        var bottom = dock.exists && dock.isHittable ? min(viewport.maxY, dock.frame.minY - 12) : viewport.maxY
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists { bottom = min(bottom, keyboard.frame.minY) }
        return CGRect(x: viewport.minX, y: top, width: viewport.width, height: max(0, bottom - top))
    }

    private func isFullyVisible(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        guard element.exists, element.isHittable else { return false }
        let viewport = scrollableViewport(in: app)
        let bottom = viewport.maxY
        return element.frame.minY >= viewport.minY && element.frame.maxY <= bottom
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<24 {
            if isFullyVisible(element, in: app) { return }
            let viewport = scrollableViewport(in: app)
            let down = element.exists && element.frame.minY < viewport.minY
            let scrollView = mainScrollView(in: app)
            let origin = scrollView.coordinate(withNormalizedOffset: .zero)
            // ScrollView의 접근성 frame은 키보드 아래까지 이어질 수 있다. 가려지지 않은 영역 안에서 드래그한다.
            let start = origin.withOffset(CGVector(dx: viewport.minX - scrollView.frame.minX + viewport.width * 0.9, dy: viewport.minY - scrollView.frame.minY + viewport.height * (down ? 0.3 : 0.8)))
            let end = origin.withOffset(CGVector(dx: viewport.minX - scrollView.frame.minX + viewport.width * 0.9, dy: viewport.minY - scrollView.frame.minY + viewport.height * (down ? 0.8 : 0.3)))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        capture(app, name: "scroll-failure-\(element.identifier)")
        print("SCROLL GEOMETRY app=\(app.frame) viewport=\(scrollableViewport(in: app)) target=\(element.frame) dock=\(app.buttons["tab.history"].frame) hittable=\(element.isHittable)")
        XCTFail("스크롤 후에도 완전히 보이지 않음: \(element.identifier)", file: file, line: line)
    }

    private func assertHistoryEndIsAboveDock(_ app: XCUIApplication) {
        let end = app.staticTexts["history.end"]
        scrollTo(end, in: app)
        XCTAssertTrue(isFullyVisible(end, in: app))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history.keyword.")).allElementsBoundByIndex
        let last = rows.filter(\.isHittable).max { $0.frame.maxY < $1.frame.maxY }
        XCTAssertNotNil(last)
        if let last {
            XCTAssertTrue(isFullyVisible(last, in: app))
            XCTAssertLessThan(last.frame.maxY, app.buttons["tab.history"].frame.minY)
        }
    }

    /// 상태 표시줄·카드를 피한 화면 가장자리의 실제 렌더링 색을 검사한다.
    private func backgroundBrightness(_ app: XCUIApplication) -> Double? {
        guard let image = XCUIScreen.main.screenshot().image.cgImage, app.frame.width > 0 else { return nil }
        let scale = CGFloat(image.width) / app.frame.width
        guard let pixel = image.cropping(to: CGRect(x: 4 * scale, y: 120 * scale, width: 1, height: 1)) else { return nil }
        var rgba = [UInt8](repeating: 0, count: 4)
        let drawn = rgba.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return true
        }
        guard drawn else { return nil }
        return (Double(rgba[0]) + Double(rgba[1]) + Double(rgba[2])) / (3 * 255)
    }

    private func assertTheme(_ app: XCUIApplication, dark: Bool, file: StaticString = #filePath, line: UInt = #line) {
        // appearance setter 반환 시점에는 시스템 전환 애니메이션이 아직 진행 중일 수 있다.
        let rendered = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            guard let brightness = self.backgroundBrightness(app) else { return false }
            return dark ? brightness < 0.2 : brightness > 0.8
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [rendered], timeout: 6), .completed, "시스템 테마가 실제 화면에 반영되어야 함", file: file, line: line)
    }

    func testBottomTabsAndPeriodHistory() {
        let app = launch()
        XCTAssertTrue(app.buttons["tab.history"].waitForExistence(timeout: 10))
        for tab in ["today", "ranking", "history", "personal"] {
            let button = app.buttons["tab.\(tab)"]
            XCTAssertTrue(button.isHittable)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        }
        capture(app, name: "01-ranking-white-dock")
        app.buttons["tab.history"].tap()
        XCTAssertTrue(app.buttons["history.period.week"].waitForExistence(timeout: 5))
        capture(app, name: "02-week-history")
        for period in ["month", "year"] {
            app.buttons["history.period.\(period)"].tap()
            XCTAssertTrue(app.buttons["history.previous"].isHittable)
        }
        capture(app, name: "03-year-history")
        XCTAssertFalse(app.buttons["history.next"].isEnabled)
        app.buttons["history.previous"].tap()
        XCTAssertTrue(app.buttons["history.next"].isEnabled)
        app.buttons["history.current"].tap()
        XCTAssertFalse(app.buttons["history.next"].isEnabled)

        let search = app.textFields["history.search"]
        scrollTo(search, in: app)
        search.tap()
        search.typeText("Coffee")
        let keyword = app.buttons["history.keyword.coffee"]
        scrollTo(keyword, in: app)
        keyword.tap()
        XCTAssertTrue(app.buttons["history.detail.close"].waitForExistence(timeout: 5))
        capture(app, name: "04-keyword-history-detail")
        app.buttons["history.detail.close"].tap()
        XCTAssertTrue(app.buttons["tab.personal"].waitForExistence(timeout: 5))
        assertHistoryEndIsAboveDock(app)
        app.buttons["tab.personal"].tap()
        capture(app, name: "05-personal-history")
        app.buttons["tab.today"].tap()
        capture(app, name: "06-submitted-today")
    }

    func testInputAndLockedRankingKeepNavigation() {
        let app = launch(input: true)
        XCTAssertTrue(app.textFields["today.input"].waitForExistence(timeout: 10))
        capture(app, name: "07-input-white-dock")
        app.buttons["tab.ranking"].tap()
        XCTAssertTrue(app.buttons["tab.today"].isHittable)
        app.buttons["tab.history"].tap()
        XCTAssertTrue(app.buttons["history.period.week"].waitForExistence(timeout: 5))
        app.buttons["tab.personal"].tap()
        XCTAssertTrue(app.buttons["personal.period.month"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["personal.empty"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["personal.totalInputs"].label, "0")
    }

    func testArabicTabLabelsAndHistoryLayout() {
        let app = launch(language: "ar")
        XCTAssertTrue(app.buttons["tab.history"].waitForExistence(timeout: 10))
        app.buttons["tab.history"].tap()
        XCTAssertTrue(app.buttons["history.period.year"].waitForExistence(timeout: 5))
        app.buttons["history.period.year"].tap()
        for tab in ["today", "ranking", "history", "personal"] {
            XCTAssertTrue(app.buttons["tab.\(tab)"].isHittable)
        }
        capture(app, name: "08-arabic-history-rtl")
        assertHistoryEndIsAboveDock(app)
        capture(app, name: "09-arabic-history-end")
        app.buttons["tab.personal"].tap()
        XCTAssertTrue(app.buttons["personal.period.month"].waitForExistence(timeout: 5))
        app.buttons["personal.period.year"].tap()
        app.buttons["personal.previous"].tap()
        XCTAssertTrue(app.buttons["personal.next"].isEnabled)
        app.buttons["personal.current"].tap()
        XCTAssertFalse(app.buttons["personal.next"].isEnabled)
        capture(app, name: "14-arabic-personal-year")
        scrollTo(app.staticTexts["personal.end"], in: app)
        XCTAssertTrue(isFullyVisible(app.staticTexts["personal.end"], in: app))
    }

    func testPersonalHistoryPeriodsNavigationAndEmptyState() {
        let app = launch()
        app.buttons["tab.personal"].tap()
        XCTAssertTrue(app.buttons["personal.period.month"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["personal.period.month"].isSelected)
        XCTAssertFalse(app.buttons["personal.next"].isEnabled)
        let monthTitle = app.buttons["personal.datePicker"].value as? String
        XCTAssertNotNil(monthTitle)
        let monthCount = app.staticTexts["personal.totalInputs"].label
        XCTAssertNotEqual(monthCount, "0")
        capture(app, name: "15-personal-month")

        app.buttons["personal.previous"].tap()
        XCTAssertNotEqual(app.buttons["personal.datePicker"].value as? String, monthTitle)
        XCTAssertTrue(app.buttons["personal.next"].isEnabled)
        XCTAssertNotEqual(app.staticTexts["personal.totalInputs"].label, "0")
        app.buttons["personal.next"].tap()
        XCTAssertEqual(app.buttons["personal.datePicker"].value as? String, monthTitle)
        XCTAssertEqual(app.staticTexts["personal.totalInputs"].label, monthCount)

        for period in ["week", "year"] {
            app.buttons["personal.period.\(period)"].tap()
            XCTAssertTrue(app.buttons["personal.period.\(period)"].isSelected)
            if app.buttons["personal.current"].exists { app.buttons["personal.current"].tap() }
            XCTAssertFalse(app.buttons["personal.next"].isEnabled)
            capture(app, name: "16-personal-\(period)")
        }
        scrollTo(app.staticTexts["personal.keyword.h4"], in: app)
        XCTAssertTrue(isFullyVisible(app.staticTexts["personal.keyword.h4"], in: app))
        scrollTo(app.staticTexts["personal.end"], in: app)
        XCTAssertTrue(isFullyVisible(app.staticTexts["personal.end"], in: app))
        capture(app, name: "17-personal-year-end")

        scrollTo(app.buttons["personal.datePicker"], in: app)
        app.buttons["personal.datePicker"].tap()
        let close = app.buttons["personal.datePicker.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(app.buttons["personal.period.year"].isSelected)
        app.buttons["personal.previous"].tap()
        XCTAssertNotEqual(app.staticTexts["personal.totalInputs"].label, "0")
        app.buttons["personal.previous"].tap()
        XCTAssertEqual(app.staticTexts["personal.totalInputs"].label, "0")
        scrollTo(app.staticTexts["personal.empty"], in: app)
        XCTAssertTrue(isFullyVisible(app.staticTexts["personal.empty"], in: app))
        capture(app, name: "18-personal-empty-period")
        scrollTo(app.buttons["personal.current"], in: app)
        app.buttons["personal.current"].tap()

        app.buttons["tab.history"].tap()
        XCTAssertTrue(app.buttons["history.period.week"].isSelected)
        app.buttons["tab.personal"].tap()
        XCTAssertTrue(app.buttons["personal.period.year"].isSelected)
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        assertTheme(app, dark: true)
        capture(app, name: "19-dark-personal-year")
    }

    func testSystemThemeCountsChartAndLastRow() throws {
        let app = launch(dark: true)
        defer { XCUIDevice.shared.appearance = .light }
        let myCount = app.staticTexts["ranking.myInputs"]
        XCTAssertTrue(myCount.waitForExistence(timeout: 10))
        XCTAssertEqual(myCount.label, "오늘 1,290회 입력")
        assertTheme(app, dark: true)
        XCTAssertTrue(app.staticTexts["ranking.totalInputs"].isHittable)
        capture(app, name: "10-dark-ranking-counts")

        let firstCount = app.staticTexts["ranking.inputs.아이유 신곡"]
        scrollTo(firstCount, in: app)
        XCTAssertEqual(firstCount.label, "오늘 2,453회 입력")
        app.buttons["ranking.mode.likes"].tap()
        scrollTo(firstCount, in: app)
        XCTAssertEqual(firstCount.label, "오늘 2,453회 입력")

        app.buttons["tab.history"].tap()
        XCTAssertTrue(app.buttons["history.period.week"].waitForExistence(timeout: 5))
        let explanation = app.staticTexts["history.chart.explanation"]
        scrollTo(explanation, in: app)
        XCTAssertTrue(explanation.label.contains("순위나 좋아요 수가 아닙니다"))
        let plot = app.descendants(matching: .any).matching(identifier: "history.chart.plot").firstMatch
        scrollTo(plot, in: app)
        plot.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.45)).tap()
        XCTAssertTrue(app.staticTexts["history.chart.selectedCount"].waitForExistence(timeout: 5))
        capture(app, name: "11-dark-history-chart-value")
        assertHistoryEndIsAboveDock(app)
        capture(app, name: "12-dark-history-end")

        XCUIDevice.shared.appearance = .light
        XCTAssertTrue(app.buttons["tab.history"].isHittable)
        assertTheme(app, dark: false)
        assertHistoryEndIsAboveDock(app)
        capture(app, name: "13-light-history-end")
    }

    func testLikesAllTimePeriodsSearchAndToggle() {
        let app = launch(language: "en")
        app.buttons["tab.personal"].tap()
        app.buttons["personal.mode.likes"].tap()
        XCTAssertTrue(app.buttons["personal.likes.allTime"].isSelected)
        XCTAssertEqual(app.staticTexts["personal.likes.total"].label, "4")
        capture(app, name: "20-personal-all-time-likes")
        scrollTo(app.staticTexts["personal.likes.end"], in: app)
        XCTAssertTrue(isFullyVisible(app.staticTexts["personal.likes.end"], in: app))
        scrollTo(app.buttons["personal.likes.byPeriod"], in: app)
        app.buttons["personal.likes.byPeriod"].tap()
        for period in ["week", "month", "year"] {
            scrollTo(app.buttons["personal.likes.period.\(period)"], in: app)
            app.buttons["personal.likes.period.\(period)"].tap()
            XCTAssertTrue(app.buttons["personal.likes.period.\(period)"].isSelected)
        }
        app.buttons["personal.likes.previous"].tap()
        XCTAssertEqual(app.staticTexts["personal.likes.total"].label, "1")
        scrollTo(app.buttons["personal.likes.allTime"], in: app)
        app.buttons["personal.likes.allTime"].tap()
        let search = app.textFields["personal.likes.search"]
        scrollTo(search, in: app)
        search.tap()
        search.typeText("AI Agents")
        XCTAssertEqual(app.staticTexts["personal.likes.total"].label, "1")
        app.buttons["personal.likes.clearSearch"].tap()

        app.buttons["tab.ranking"].tap()
        let like = app.buttons["ranking.like.ai agents"]
        scrollTo(like, in: app)
        like.tap()
        app.buttons["tab.personal"].tap()
        XCTAssertEqual(app.staticTexts["personal.likes.total"].label, "5")
        app.buttons["tab.ranking"].tap()
        scrollTo(like, in: app)
        like.tap()
        app.buttons["tab.personal"].tap()
        XCTAssertEqual(app.staticTexts["personal.likes.total"].label, "4")
        scrollTo(app.buttons["personal.mode.submissions"], in: app)
        app.buttons["personal.mode.submissions"].tap()
        XCTAssertTrue(app.buttons["personal.period.month"].isSelected)
    }

    func testLargeGermanTextAndInformationAccess() {
        let app = launch(language: "de", input: true, largeText: true)
        for tab in ["today", "ranking", "history", "personal"] {
            XCTAssertTrue(app.buttons["tab.\(tab)"].isHittable)
            XCTAssertGreaterThanOrEqual(app.buttons["tab.\(tab)"].frame.height, 44)
        }
        let input = app.textFields["today.input"]
        scrollTo(input, in: app)
        XCTAssertGreaterThan(input.frame.height, 60, "최대 Dynamic Type가 실제 입력 필드에 반영되어야 함")
        let submit = app.buttons["today.submit"]
        scrollTo(submit, in: app)
        capture(app, name: "21-large-german-input")
        app.buttons["tab.personal"].tap()
        scrollTo(app.buttons["personal.mode.likes"], in: app)
        app.buttons["personal.mode.likes"].tap()
        scrollTo(app.staticTexts["personal.likes.end"], in: app)
        XCTAssertTrue(isFullyVisible(app.staticTexts["personal.likes.end"], in: app))
        capture(app, name: "22-large-german-likes-end")
        scrollTo(app.buttons["app.information"], in: app)
        app.buttons["app.information"].tap()
        XCTAssertTrue(app.buttons["app.information.close"].waitForExistence(timeout: 5))
        let privacy = app.descendants(matching: .any).matching(identifier: "app.privacy").firstMatch
        XCTAssertTrue(privacy.exists)
        app.buttons["app.information.close"].tap()
    }

    func testReviewDeviceNavigationAndRotation() {
        let app = launch(language: "en")
        defer { XCUIDevice.shared.orientation = .portrait }
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            for tab in ["today", "ranking", "history", "personal"] {
                let button = app.buttons["tab.\(tab)"]
                XCTAssertTrue(button.waitForExistence(timeout: 5))
                XCTAssertTrue(button.isHittable)
                XCTAssertGreaterThanOrEqual(button.frame.height, 44)
                button.tap()
            }
            capture(app, name: "23-review-device-\(orientation.rawValue)")
        }
        app.buttons["personal.mode.likes"].tap()
        scrollTo(app.staticTexts["personal.likes.end"], in: app)
        XCTAssertTrue(isFullyVisible(app.staticTexts["personal.likes.end"], in: app))
    }

    /// 명시적으로 선택해 실행하는 촬영 테스트. 실제 CloudKit 데이터나 사용자 오늘 입력을 변경하지 않는다.
    func testCaptureStoreScreenshots() throws {
        guard ProcessInfo.processInfo.environment["WAVY_CAPTURE_SCREENSHOTS"] == "1" else {
            throw XCTSkip("Run explicitly with WAVY_CAPTURE_SCREENSHOTS=1")
        }
        defer { XCUIDevice.shared.appearance = .light }
        for language in ["ko", "en", "ja"] {
            let inputApp = launch(language: language, input: true)
            XCTAssertTrue(inputApp.buttons["today.submit"].waitForExistence(timeout: 10))
            assertTheme(inputApp, dark: false)
            capture(inputApp, name: "store-\(language)-01-today")
            inputApp.terminate()

            let app = launch(language: language)
            XCTAssertTrue(app.staticTexts["ranking.myInputs"].waitForExistence(timeout: 10))
            assertTheme(app, dark: false)
            capture(app, name: "store-\(language)-02-rankings")
            app.buttons["tab.history"].tap()
            let plot = app.descendants(matching: .any).matching(identifier: "history.chart.plot").firstMatch
            scrollTo(plot, in: app)
            capture(app, name: "store-\(language)-03-history")
            let keyword = app.buttons["history.keyword.coffee"]
            scrollTo(keyword, in: app)
            keyword.tap()
            XCTAssertTrue(app.buttons["history.detail.close"].waitForExistence(timeout: 5))
            // 차트가 온전히 보이도록 시트를 펼친다.
            let sheet = app.scrollViews.allElementsBoundByIndex.max { $0.frame.height < $1.frame.height }
            sheet?.swipeUp()
            capture(app, name: "store-\(language)-04-keyword-detail")
            app.buttons["history.detail.close"].tap()
            app.buttons["tab.personal"].tap()
            XCTAssertTrue(app.buttons["personal.period.month"].waitForExistence(timeout: 5))
            capture(app, name: "store-\(language)-05-personal")
            app.buttons["personal.mode.likes"].tap()
            XCTAssertTrue(app.buttons["personal.likes.allTime"].isSelected)
            // 터치 직후의 pressed 색상이 아닌 안정된 선택 상태를 촬영한다.
            app.staticTexts["personal.likes.total"].tap()
            capture(app, name: "store-\(language)-06-likes")
            app.terminate()
        }
    }
}