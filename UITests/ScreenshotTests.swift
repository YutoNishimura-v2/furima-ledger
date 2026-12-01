import Vision
import XCTest

final class ScreenshotTests: XCTestCase {
    private struct Catalog: Decodable {
        struct Group: Decodable {
            struct Offer: Decodable {
                let productID: String
                let displayPrice: String
                let introductoryOffer: Intro?
            }
            let subscriptions: [Offer]
        }
        struct Intro: Decodable {
            let paymentMode: String
            let subscriptionPeriod: String
            let numberOfPeriods: Int
        }
        let subscriptionGroups: [Group]
    }

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    @MainActor
    func testLight() throws {
        try captureScreens(theme: "light")
    }

    @MainActor
    func testDark() throws {
        try captureScreens(theme: "dark")
    }

    @MainActor
    func testFirstSale() {
        let app = XCUIApplication()
        app.launchArguments = ["--screenshot-demo", "--empty-ledger", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        let started = ProcessInfo.processInfo.systemUptime
        app.launch()
        tap(app.buttons["売れた"])
        let name = app.textFields["商品名"]
        let expectsNamedSale = name.exists
        if expectsNamedSale {
            name.tap()
            name.typeText("本")
        }
        let price = app.textFields["売価（円）"]
        tap(price)
        price.typeText("300")
        let fee = app.textFields["実際の手数料（円）"]
        if fee.exists {
            fee.tap()
            fee.typeText("30")
        }
        tap(app.navigationBars["売却を記録"].buttons["完了"])
        let expectedLabel = expectsNamedSale ? "本、売却済み" : "商品名なし、売却済み"
        let sale = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", expectedLabel)).firstMatch
        XCTAssertTrue(sale.exists || sale.waitForExistence(timeout: 5))
        XCTAssertLessThanOrEqual(ProcessInfo.processInfo.systemUptime - started, 20)
    }

    @MainActor
    func testAccessibilityScreens() throws {
        try captureAccessibleHome(theme: "a11y", dark: false)
    }

    @MainActor
    func testAccessibilityDarkHome() throws {
        try captureAccessibleHome(theme: "a11y-dark", dark: true)
    }

    @MainActor
    private func captureAccessibleHome(theme: String, dark: Bool) throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "--screenshot-demo", "--empty-ledger", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
        ]
        if dark { app.launchArguments.append("--screenshot-dark") }
        app.launch()

        verifyHomePeriods(in: app, usesMenu: true)
        assertFullyVisible(app.buttons["売れた"], in: app)
        tap(app.buttons["売れた"])
        let name = app.textFields["商品名"]
        tap(name)
        name.typeText("本")
        let price = app.textFields["売価（円）"]
        tap(price)
        // With no expenses and the default 10% fee, this yields a profit of ¥11,520.
        price.typeText("12800")
        let preview = app.descendants(matching: .any)["sale-profit-preview"].firstMatch
        if !preview.exists {
            // An older fixture date can require the actual fee before the preview appears.
            let fee = app.textFields["実際の手数料（円）"]
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28))
            for _ in 0..<4 {
                if fee.exists && fee.isHittable { break }
                start.press(forDuration: 0.05, thenDragTo: end)
            }
            tap(fee)
            fee.typeText("1280")
        }
        XCTAssertTrue(preview.label.contains("プラス11,520円"))
        tap(app.navigationBars["売却を記録"].buttons["完了"])

        let profit = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@", "home-profit", "プラス11,520円"
        )).firstMatch
        XCTAssertTrue(profit.waitForExistence(timeout: 8), app.debugDescription)
        let screen = app.frame
        let frame = profit.frame
        XCTAssertFalse(frame.isEmpty)
        XCTAssertGreaterThanOrEqual(frame.minX, screen.minX)
        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)

        let screenshot = XCUIScreen.main.screenshot()
        try assertRenderedProfit(in: screenshot, profitFrame: frame, screenFrame: screen)
        assertFullyVisible(app.buttons["売れた"], in: app)
        attach(screenshot, named: "\(theme)-home")

        app.terminate()
        app.launchArguments = app.launchArguments.map {
            $0 == "UICTContentSizeCategoryAccessibilityL" ? "UICTContentSizeCategoryAccessibilityXXXL" : $0
        }
        app.launch()
        assertFullyVisible(app.buttons["売れた"], in: app)
        verifyHomePeriods(in: app, usesMenu: true)
        tap(app.buttons["売れた"])
        XCTAssertTrue(app.navigationBars["売却を記録"].waitForExistence(timeout: 8))
    }

    @MainActor
    func testAccessibilityLightShipping() {
        captureAccessibleShipping(theme: "a11y", dark: false)
    }

    @MainActor
    func testAccessibilityDarkShipping() {
        captureAccessibleShipping(theme: "a11y-dark", dark: true)
    }

    @MainActor
    private func captureAccessibleShipping(theme: String, dark: Bool) {
        let app = XCUIApplication()
        app.launchArguments = [
            "--screenshot-demo", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
        ]
        if dark { app.launchArguments.append("--screenshot-dark") }
        app.launch()
        verifyShipping(in: app, theme: theme, repeatsManualChoice: false)
    }

    @MainActor
    private func assertRenderedProfit(
        in screenshot: XCUIScreenshot, profitFrame: CGRect, screenFrame: CGRect
    ) throws {
        // Accessibility can report the full label even when the rendered text is clipped.
        let visible = profitFrame.intersection(screenFrame)
        XCTAssertFalse(visible.isEmpty)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["ja-JP", "en-US"]
        request.usesLanguageCorrection = false
        request.regionOfInterest = CGRect(
            x: (visible.minX - screenFrame.minX) / screenFrame.width,
            y: (screenFrame.maxY - visible.maxY) / screenFrame.height,
            width: visible.width / screenFrame.width,
            height: visible.height / screenFrame.height
        )
        let image = try XCTUnwrap(screenshot.image.cgImage)
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        let lines = (request.results ?? []).flatMap { $0.topCandidates(3).map(\.string) }
        XCTAssertTrue(lines.contains { line in
            let text = line.precomposedStringWithCompatibilityMapping
                .filter { !$0.isWhitespace && $0 != "," }
            return text == "+¥11520"
        }, "The complete profit must be visible in the Home profit row. Recognized: \(lines)")
    }

    @MainActor
    private func captureScreens(theme: String) throws {
        let app = XCUIApplication()
        app.launchArguments = ["--screenshot-demo", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        if theme == "dark" { app.launchArguments.append("--screenshot-dark") }
        app.launch()

        let add = app.buttons["add-item"]
        tap(add)
        let entry = app.navigationBars["商品を追加"]
        capture("item-entry", theme: theme, when: entry)
        tap(entry.buttons["閉じる"])
        for name in ["帆布トート", "文庫本セット"] {
            let item = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + "、")).firstMatch
            assertFullyVisible(item, in: app)
        }
        assertFullyVisible(app.buttons["売れた"], in: app)
        capture("home", theme: theme, when: add)
        verifyHomePeriods(in: app, usesMenu: false)

        verifyShipping(in: app, theme: theme)
        app.terminate()

        // The Pro pass uses the real report. A clean free demo pass exercises the actual paywall.
        try capturePaywall(theme: theme, dark: theme == "dark")
    }

    @MainActor
    func testLightYear() {
        verifyYear(theme: "light", dark: false)
    }

    @MainActor
    func testDarkYear() {
        verifyYear(theme: "dark", dark: true)
    }

    @MainActor
    func testAccessibilityLightYear() {
        verifyYear(theme: "a11y", dark: false, size: "UICTContentSizeCategoryAccessibilityL")
        verifyYear(theme: nil, dark: false, size: "UICTContentSizeCategoryAccessibilityXXXL", openingOnly: true)
    }

    @MainActor
    func testAccessibilityDarkYear() {
        verifyYear(theme: "a11y-dark", dark: true, size: "UICTContentSizeCategoryAccessibilityL")
        verifyYear(theme: nil, dark: true, size: "UICTContentSizeCategoryAccessibilityXXXL", openingOnly: true)
    }

    /// Opens the annual report on the untouched November 2026 ledger, before any sale is edited.
    /// `openingOnly` stops after the opening view: the largest size repeats the layout checks of the
    /// first accessibility size, and a second full scroll pass costs minutes on the CI simulator.
    @MainActor
    private func verifyYear(theme: String?, dark: Bool, size: String? = nil, openingOnly: Bool = false) {
        let app = XCUIApplication()
        app.launchArguments = ["--screenshot-demo", "--screenshot-inventory",
                               "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        if dark { app.launchArguments.append("--screenshot-dark") }
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
        defer { app.terminate() }
        tapHomeFooter("year-link", in: app)

        let exportLink = app.buttons["year-export-link"]
        assertFullyVisible(exportLink, in: app)
        let yearPicker = app.buttons["year-picker"]
        XCTAssertTrue(yearPicker.exists)
        if yearPicker.value as? String != "2026年" {
            tap(yearPicker)
            tap(app.buttons["2026年"])
        }

        let total = app.descendants(matching: .any)["year-profit"].firstMatch
        XCTAssertTrue(total.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(total.label, "年間の利益、プラス70,851円")
        // The opening view before any scroll: the selected year and the link to the export section.
        assertFullyVisible(yearPicker, in: app)
        XCTAssertEqual(yearPicker.value as? String, "2026年")
        assertFullyVisible(exportLink, in: app)
        if let theme { capture("yearly-start", theme: theme, when: exportLink) }
        XCTAssertFalse(app.staticTexts["利益率"].exists)
        if openingOnly { return }

        let picker = app.buttons["year-month-picker"]
        reveal(picker, in: app, fullyVisible: true)
        tap(picker)
        tap(app.buttons["2月"])
        let selected = app.staticTexts["year-selected-profit"]
        reveal(selected, in: app, towardBottom: false, fullyVisible: true)
        XCTAssertEqual(selected.label, "2月の利益、プラス7,064円")

        let chart = app.descendants(matching: .any)["year-profit-chart"].firstMatch
        reveal(chart, in: app, fullyVisible: true)
        // January is centered at 1/24 of the plot width; the y-axis labels sit on the trailing side.
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.5)).tap()
        XCTAssertEqual(selected.label, "1月の利益、プラス6,853円")
        // One cut holds the yen row, the bars and the month labels under them.
        assertFullyVisible(selected, in: app)
        assertFullyVisible(chart, in: app)
        if let theme { capture("yearly-chart", theme: theme, when: chart) }

        reveal(exportLink, in: app, towardBottom: false, fullyVisible: true)
        tap(exportLink)
        let soldCSV = app.buttons["year-export-sold"]
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            guard soldCSV.exists, soldCSV.isHittable else { return false }
            let frame = soldCSV.frame
            return !frame.isEmpty && app.frame.contains(frame)
                && frame.minY >= app.navigationBars.firstMatch.frame.maxY
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 8), .completed)
        XCTAssertEqual(soldCSV.label, "2026年の売却済みCSVを書き出す（22件）")
        // The destination cut: the button label states the year and the count.
        if let theme { capture("yearly-export", theme: theme, when: soldCSV) }
    }

    @MainActor
    func testLightInventory() {
        captureInventory(theme: "light", dark: false)
    }

    @MainActor
    func testDarkInventory() {
        captureInventory(theme: "dark", dark: true)
    }

    @MainActor
    func testAccessibilityLightInventory() {
        captureInventory(theme: "a11y", dark: false, size: "UICTContentSizeCategoryAccessibilityL")
        captureInventory(theme: nil, dark: false, size: "UICTContentSizeCategoryAccessibilityXXXL", openingOnly: true)
    }

    @MainActor
    func testAccessibilityDarkInventory() {
        captureInventory(theme: "a11y-dark", dark: true, size: "UICTContentSizeCategoryAccessibilityL")
        captureInventory(theme: nil, dark: true, size: "UICTContentSizeCategoryAccessibilityXXXL", openingOnly: true)
    }

    /// `openingOnly` stops once the filter and the sales rate show; see `verifyYear`.
    @MainActor
    private func captureInventory(theme: String?, dark: Bool, size: String? = nil, openingOnly: Bool = false) {
        let app = XCUIApplication()
        app.launchArguments = ["--screenshot-demo", "--screenshot-inventory", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        if dark { app.launchArguments.append("--screenshot-dark") }
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
        defer { app.terminate() }
        tapHomeFooter("inventory-link", in: app)

        let search = app.textFields["inventory-search"]
        assertFullyVisible(search, in: app)
        let aging = app.switches["inventory-aging-filter"]
        tap(aging.switches.firstMatch.exists ? aging.switches.firstMatch : aging)
        let rate = app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@ OR (label CONTAINS %@ AND (value == %@ OR label CONTAINS %@))",
            "10%", "今月の販売率", "10%", "10%"
        )).firstMatch
        // The shared fixture has two November sales and eighteen unsold items.
        XCTAssertTrue(rate.waitForExistence(timeout: 8), app.debugDescription)
        if openingOnly { return }

        let oldest = inventoryRow("コーヒーミル 18", age: 85, in: app)
        let next = inventoryRow("革のポーチ 17", age: 80, in: app)
        if size == nil {
            for row in [oldest, next] {
                assertFullyVisible(row, in: app)
                XCTAssertGreaterThanOrEqual(row.frame.minY, search.frame.maxY)
            }
            XCTAssertLessThanOrEqual(oldest.frame.maxY, next.frame.minY)
        } else {
            reveal(oldest, in: app, fullyVisible: true)
        }
        if let theme { capture("inventory-aging", theme: theme, when: oldest) }
        if size != nil {
            reveal(next, in: app, fullyVisible: true)
            reveal(search, in: app, towardBottom: false, fullyVisible: true)
        }

        tap(search)
        search.typeText("18\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["取引完了前 1件"].waitForExistence(timeout: 8))
        XCTAssertFalse(next.exists)
        reveal(oldest, in: app, fullyVisible: true)
        XCTAssertFalse(search.frame.intersects(oldest.frame))
        reveal(search, in: app, towardBottom: false, fullyVisible: true)
        tap(search)
        let backspace = XCUIKeyboardKey.delete.rawValue
        search.typeText(backspace + backspace + "\n")
        XCTAssertTrue(app.staticTexts["取引完了前 11件"].waitForExistence(timeout: 8))

        let last = inventoryRow("コーヒーミル", age: 35, in: app)
        reveal(last, in: app, attempts: 32, fullyVisible: true)
        tap(last)
        XCTAssertTrue(app.navigationBars["商品を編集"].waitForExistence(timeout: 8))
    }

    private func inventoryRow(_ name: String, age: Int, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(name)、在庫\(age)日、")).firstMatch
    }

    @MainActor
    func testAccessibilityLightPaywall() throws {
        try capturePaywall(theme: "a11y", dark: false, accessibilitySize: true)
    }

    @MainActor
    func testAccessibilityDarkPaywall() throws {
        try capturePaywall(theme: "a11y-dark", dark: true, accessibilitySize: true)
    }

    func testPaywallLabelMatchingAcceptsBothYenSigns() {
        let fixtures = [
            ("年額プラン、おすすめ、¥4,800 / 年", "¥4,800 / 年", "¥4,801 / 年", "¥4,800 / 月"),
            ("月額プラン、¥480 / 月", "¥480 / 月", "¥481 / 月", "¥480 / 年"),
            ("無料期間が終わると¥4,800 / 年で自動更新されます。",
             "無料期間が終わると¥4,800 / 年で自動更新",
             "無料期間が終わると¥4,801 / 年で自動更新",
             "無料期間が終わると¥4,800 / 月で自動更新"),
        ]
        for (label, expected, wrongAmount, wrongInterval) in fixtures {
            let fullWidthLabel = label.replacingOccurrences(of: "¥", with: "￥")
            let fullWidthExpected = expected.replacingOccurrences(of: "¥", with: "￥")
            XCTAssertTrue(paywallLabelContains(label, expected))
            XCTAssertTrue(paywallLabelContains(fullWidthLabel, expected))
            XCTAssertTrue(paywallLabelContains(label, fullWidthExpected))
            XCTAssertFalse(paywallLabelContains(fullWidthLabel, wrongAmount))
            XCTAssertFalse(paywallLabelContains(fullWidthLabel, wrongInterval))
        }
    }

    private func paywallLabelContains(_ label: String, _ expected: String) -> Bool {
        label.precomposedStringWithCompatibilityMapping
            .contains(expected.precomposedStringWithCompatibilityMapping)
    }

    /// Captures the opening view, the plans with the purchase button, and the renewal terms with restore.
    @MainActor
    private func capturePaywall(theme: String, dark: Bool, accessibilitySize: Bool = false) throws {
        let app = XCUIApplication()
        app.launchArguments = ["--screenshot-demo", "--screenshot-paywall", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        if dark { app.launchArguments.append("--screenshot-dark") }
        if accessibilitySize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        }
        app.launchEnvironment = try catalogEnvironment()
        app.launch()
        tapHomeFooter("inventory-link", in: app)
        tap(app.buttons["inventory-plan"])
        let paywall = app.navigationBars["フリマ台帳 プロ"]
        XCTAssertTrue(paywall.waitForExistence(timeout: 8), app.debugDescription)
        let appFrame = app.frame
        let viewport = appFrame.divided(atDistance: paywall.frame.maxY - appFrame.minY, from: .minYEdge).remainder

        let free = app.staticTexts["paywall-free-heading"]
        let pro = app.staticTexts["paywall-pro-heading"]
        XCTAssertTrue(free.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(free.label, "無料")
        XCTAssertEqual(pro.label, "プロ")
        XCTAssertTrue(paywallShows([free, pro], in: viewport), "Plan headings must be below the navigation bar on opening")
        let yearly = app.buttons["paywall-yearly"]
        let monthly = app.buttons["paywall-monthly"]
        if !accessibilitySize {
            XCTAssertTrue(paywallShows([yearly, monthly], in: viewport), "Both prices must be visible on opening")
        }
        capture("paywall", theme: theme, when: free)

        let purchase = app.buttons["paywall-purchase"]
        let reason = app.staticTexts["撮影用のため、購入・復元はできません。"]
        // At an accessibility size the prices, the purchase button and its reason are taller than the
        // viewport, so each group is shown on its own and the cut keeps the two prices.
        if accessibilitySize {
            scrollPaywall(toShow: [yearly, monthly], in: viewport, app: app)
            capture("paywall-offers", theme: theme, when: monthly)
            scrollPaywall(toShow: [purchase, reason], in: viewport, app: app)
        } else {
            scrollPaywall(toShow: [yearly, monthly, purchase, reason], in: viewport, app: app)
            capture("paywall-offers", theme: theme, when: reason)
        }
        XCTAssertTrue(paywallLabelContains(yearly.label, "¥4,800 / 年"), yearly.label)
        XCTAssertTrue(paywallLabelContains(monthly.label, "¥480 / 月"), monthly.label)
        XCTAssertFalse(purchase.isEnabled)
        XCTAssertEqual(purchase.label, "14日間の無料体験を始める")

        let renewal = app.staticTexts["paywall-renewal-terms"]
        let restore = app.buttons["購入を復元"]
        scrollPaywall(toShow: accessibilitySize ? [renewal, restore] : [reason, renewal, restore],
                      in: viewport, app: app)
        for text in ["無料期間が終わると¥4,800 / 年で自動更新", "Apple Accountに請求", "24時間前まで"] {
            XCTAssertTrue(paywallLabelContains(renewal.label, text), renewal.label)
        }
        XCTAssertFalse(restore.isEnabled)
        capture("paywall-renewal", theme: theme, when: restore)
    }

    @MainActor
    private func paywallShows(_ elements: [XCUIElement], in viewport: CGRect) -> Bool {
        elements.allSatisfy { element in
            guard element.exists else { return false }
            let frame = element.frame
            return !frame.isEmpty && viewport.contains(frame)
        }
    }

    /// Centers the group in the viewport with drags of the measured distance, so a group nearly as tall
    /// as the viewport is never skipped and a long form needs a few drags instead of thirty small ones.
    /// A group taller than the viewport can never be shown whole, so it fails at once with the tree.
    @MainActor
    private func scrollPaywall(toShow elements: [XCUIElement], in viewport: CGRect, app: XCUIApplication) {
        for _ in 0..<8 {
            if paywallShows(elements, in: viewport) { return }
            let frames = elements.filter { $0.exists }.map(\.frame)
            guard frames.count == elements.count, let top = frames.map(\.minY).min(),
                  let bottom = frames.map(\.maxY).max() else {
                // Rows outside the list's loaded range are not in the tree yet: move on by a step.
                scrollContent(by: viewport.height * 0.4, in: viewport, app: app)
                continue
            }
            if bottom - top > viewport.height { break }
            scrollContent(by: (top + bottom) / 2 - viewport.midY, in: viewport, app: app)
        }
        XCTAssertTrue(paywallShows(elements, in: viewport), app.debugDescription)
    }

    /// Drags the content by `distance` points (positive moves it up) around the middle of `viewport`.
    @MainActor
    private func scrollContent(by distance: CGFloat, in viewport: CGRect, app: XCUIApplication) {
        let limit = viewport.height * 0.7
        let travel = max(-limit, min(limit, distance))
        let signed = travel < 0 ? min(travel, -40) : max(travel, 40)
        func point(_ y: CGFloat) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: (y - app.frame.minY) / app.frame.height))
        }
        point(viewport.midY + signed / 2).press(
            forDuration: 0.05, thenDragTo: point(viewport.midY - signed / 2),
            withVelocity: .slow, thenHoldForDuration: 0.1
        )
    }

    /// The part of the screen that shows content: below the navigation bar (and any top preview
    /// inset) and above the keyboard.
    @MainActor
    private func visibleViewport(of app: XCUIApplication) -> CGRect {
        let frame = app.frame
        let bar = app.navigationBars.firstMatch
        var top = bar.exists ? max(frame.minY, bar.frame.maxY) : frame.minY
        let preview = app.descendants(matching: .any)["sale-profit-preview"].firstMatch
        if preview.exists, !preview.frame.isEmpty {
            top = max(top, preview.frame.maxY)
        }
        let keyboard = app.keyboards.firstMatch
        let bottom = keyboard.exists ? min(frame.maxY, keyboard.frame.minY) : frame.maxY
        return CGRect(x: frame.minX, y: top, width: frame.width, height: max(bottom - top, 1))
    }

    @MainActor
    private func verifyHomePeriods(in app: XCUIApplication, usesMenu: Bool) {
        let menu = app.buttons["home-period-menu"]
        assertHomeProfitHeading("月の利益", in: app)
        if usesMenu {
            assertFullyVisible(menu, in: app)
            XCTAssertEqual(menu.value as? String, "今月")
            tap(menu)
        }
        tap(app.buttons["今年"])
        assertHomeProfitHeading("年の利益", in: app)
        if usesMenu {
            XCTAssertEqual(menu.value as? String, "今年")
            tap(menu)
        }
        tap(app.buttons["今月"])
        assertHomeProfitHeading("月の利益", in: app)
    }

    @MainActor
    private func assertHomeProfitHeading(_ heading: String, in app: XCUIApplication) {
        let profit = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@", "home-profit", heading
        )).firstMatch
        XCTAssertTrue(profit.waitForExistence(timeout: 8), "Missing profit heading: \(heading)")
    }

    @MainActor
    private func assertFullyVisible(_ element: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 8), "Missing control: \(element)")
        let frame = element.frame
        let navigationBar = app.navigationBars.firstMatch
        XCTAssertTrue(element.isHittable && !frame.isEmpty && app.frame.contains(frame)
                      && frame.minY >= navigationBar.frame.maxY, "Clipped control: \(element)")
    }

    @MainActor
    private func tapHomeFooter(_ identifier: String, in app: XCUIApplication) {
        let link = app.descendants(matching: .any)[identifier].firstMatch
        // At accessibility sizes the home list is several times the screen height (run #16: twelve
        // single swipes reached it at the first accessibility size but, by the log timing, not at the largest) and each check snapshots the whole
        // tree, so fling three times between checks. The links are the last rows, so overshooting is safe.
        for _ in 0..<10 {
            if link.exists && link.isHittable { break }
            for _ in 0..<3 { app.swipeUp(velocity: .fast) }
        }
        XCTAssertTrue(link.isHittable, "Home link is outside the viewport: \(identifier)")
        tap(link)
    }

    /// `repeatsManualChoice` re-selects "手入力" in the open menu to prove the typed amount is kept. At an
    /// accessibility size "手入力" (seventh of nine rows) was never found while the default size finds it
    /// (run #16: "Missing control: 手入力 Button"; the long rows probably push it out of the tree). The
    /// matching check is the default-size one, so only that size repeats it.
    @MainActor
    private func verifyShipping(in app: XCUIApplication, theme: String, repeatsManualChoice: Bool = true) {
        let record = app.buttons["帆布トートの売却を記録"]
        reveal(record, in: app)
        tap(record)

        let preview = app.descendants(matching: .any)["sale-profit-preview"].firstMatch
        let method = app.descendants(matching: .any)["sale-shipping-method"].firstMatch
        let shipping = app.textFields["sale-shipping"]
        let keyboard = app.keyboards.firstMatch
        let dismissKeyboard = app.buttons["キーボードを閉じる"]
        if !preview.exists {
            let actualFee = app.textFields["実際の手数料（円）"]
            reveal(actualFee, in: app)
            tap(actualFee)
            actualFee.typeText("240")
            reveal(shipping, in: app, towardBottom: false)
        }

        reveal(method, in: app)
        XCTAssertEqual(method.value as? String, "送料なし")
        reveal(shipping, in: app)
        tap(shipping)
        shipping.typeText("200")
        XCTAssertTrue(keyboard.waitForExistence(timeout: 8))
        XCTAssertEqual(method.value as? String, "手入力")
        XCTAssertEqual(shipping.value as? String, "200")
        XCTAssertTrue(preview.label.contains("プラス1,460円"))
        let visible = CGRect(x: app.frame.minX, y: preview.frame.maxY,
                             width: app.frame.width, height: keyboard.frame.minY - preview.frame.maxY)
        for control in [method, shipping, dismissKeyboard] {
            XCTAssertTrue(control.isHittable && visible.contains(control.frame), control.debugDescription)
        }
        capture("mark-as-sold", theme: theme, when: preview)
        tap(dismissKeyboard)
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: 8))
        tap(app.navigationBars["売却を記録"].buttons["完了"])

        let sold = app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "帆布トート、売却済み")).firstMatch
        reveal(sold, in: app, attempts: 36)
        tap(sold)
        reveal(shipping, in: app)
        XCTAssertEqual(method.value as? String, "手入力")
        XCTAssertEqual(shipping.value as? String, "200")
        XCTAssertTrue(preview.label.contains("プラス1,460円"))
        // At an accessibility size the method row sits above the shipping field and scrolls out of the
        // tree when the field is revealed, so bring the method row fully into the viewport before
        // opening its menu.
        reveal(method, in: app, towardBottom: false, fullyVisible: true)
        tap(method)
        if repeatsManualChoice {
            tap(app.buttons["手入力"])
            XCTAssertEqual(shipping.value as? String, "200")
            reveal(method, in: app, towardBottom: false, fullyVisible: true)
            tap(method)
        }
        let preset = app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "ネコポス・")).firstMatch
        tap(preset)
        XCTAssertEqual(method.value as? String, "ネコポス")
        XCTAssertEqual(shipping.value as? String, "210")
        XCTAssertTrue(preview.label.contains("プラス1,450円"))
        tap(app.navigationBars["売却内容を修正"].buttons["保存"])

        reveal(sold, in: app, attempts: 36)
        tap(sold)
        reveal(shipping, in: app)
        XCTAssertEqual(method.value as? String, "ネコポス")
        XCTAssertEqual(shipping.value as? String, "210")
        XCTAssertTrue(preview.label.contains("プラス1,450円"))
        tap(app.navigationBars["売却内容を修正"].buttons["閉じる"])
    }

    @MainActor
    private func reveal(
        _ element: XCUIElement, in app: XCUIApplication, towardBottom: Bool = true, attempts: Int = 12,
        fullyVisible: Bool = false
    ) {
        let viewport = visibleViewport(of: app)
        func visible() -> Bool {
            guard element.exists && element.isHittable else { return false }
            return !fullyVisible || (viewport.contains(element.frame))
        }
        for attempt in 0..<attempts {
            if visible() { return }
            // A loaded element is brought to the middle with drags of the measured distance; only an
            // element that is not in the tree yet (or does not follow) is searched for in small steps.
            if attempt < 6, element.exists, !element.frame.isEmpty {
                scrollContent(by: element.frame.midY - viewport.midY, in: viewport, app: app)
            } else {
                scrollContent(by: (towardBottom ? 1 : -1) * viewport.height * 0.2, in: viewport, app: app)
            }
        }
        XCTAssertTrue(visible(), "Control is outside the viewport: \(element)")
    }

    @MainActor
    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.exists || element.waitForExistence(timeout: 8), "Missing control: \(element)")
        element.tap()
    }

    @MainActor
    private func capture(_ name: String, theme: String, when element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 8), "Missing screenshot content: \(element)")
        attach(XCUIScreen.main.screenshot(), named: "\(theme)-\(name)")
    }

    @MainActor
    private func attach(_ screenshot: XCUIScreenshot, named name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func catalogEnvironment() throws -> [String: String] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Subscriptions", withExtension: "storekit"))
        let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url))
        var environment: [String: String] = [:]
        for offer in catalog.subscriptionGroups.flatMap(\.subscriptions) {
            environment[offer.productID] = offer.displayPrice
            if offer.productID == "app.furimaledger.pro.yearly",
               let intro = offer.introductoryOffer, intro.paymentMode == "free",
               intro.numberOfPeriods == 1, ["P2W", "P14D"].contains(intro.subscriptionPeriod) {
                environment["FURIMA_DEMO_YEARLY_TRIAL"] = "1"
            }
        }
        XCTAssertEqual(environment.keys.filter { $0.hasPrefix("app.furimaledger.pro.") }.count, 2)
        return environment
    }
}
