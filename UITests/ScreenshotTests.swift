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
        let app = XCUIApplication()
        app.launchArguments = [
            "--screenshot-demo", "--empty-ledger", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
        ]
        app.launch()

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
        capture("mark-as-sold", theme: "a11y", when: preview)
        XCTAssertTrue(preview.label.contains("プラス11,520円"))
        tap(app.navigationBars["売却を記録"].buttons["完了"])

        let profit = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@", "home-profit-link", "プラス11,520円"
        )).firstMatch
        XCTAssertTrue(profit.waitForExistence(timeout: 8), app.debugDescription)
        let screen = app.frame
        let frame = profit.frame
        XCTAssertFalse(frame.isEmpty)
        XCTAssertGreaterThanOrEqual(frame.minX, screen.minX)
        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)

        let screenshot = XCUIScreen.main.screenshot()
        try assertRenderedProfit(in: screenshot, profitFrame: frame, screenFrame: screen)
        attach(screenshot, named: "a11y-home")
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
        capture("home", theme: theme, when: add)

        tap(app.buttons["帆布トートの売却を記録"])
        let actualFee = app.textFields["実際の手数料（円）"]
        if actualFee.exists {
            tap(actualFee)
            actualFee.typeText("240")
        }
        let shipping = app.textFields["sale-shipping"]
        tap(shipping)
        shipping.typeText("200")
        let preview = app.descendants(matching: .any)["sale-profit-preview"].firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 8))
        XCTAssertTrue(preview.label.contains("1,460"))
        capture("mark-as-sold", theme: theme, when: preview)
        tap(app.navigationBars["売却を記録"].buttons["完了"])

        tap(app.descendants(matching: .any)["inventory-link"].firstMatch)
        let aging = app.switches["inventory-aging-filter"]
        tap(aging.switches.firstMatch.exists ? aging.switches.firstMatch : aging)
        XCTAssertTrue(app.staticTexts["登録から30日を超えた商品"].waitForExistence(timeout: 8))
        let oldest = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "85日")).firstMatch
        capture("inventory-aging", theme: theme, when: oldest)
        tap(app.navigationBars["在庫の確認"].buttons.firstMatch)

        tap(app.descendants(matching: .any)["year-link"].firstMatch)
        capture("yearly-chart", theme: theme, when: app.descendants(matching: .any)["year-profit-chart"].firstMatch)
        app.terminate()

        // The Pro pass uses the real report. A clean free demo pass exercises the actual paywall.
        app.launchArguments.append("--screenshot-paywall")
        app.launchEnvironment = try catalogEnvironment()
        app.launch()
        tap(app.descendants(matching: .any)["inventory-link"].firstMatch)
        tap(app.buttons["inventory-plan"])
        let paywall = app.navigationBars["フリマ台帳 プロ"]
        XCTAssertTrue(paywall.waitForExistence(timeout: 8), app.debugDescription)
        // Form footers can be loaded on scroll and exposed without the Text view's identifier.
        let renewal = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@ AND (identifier == %@ OR label CONTAINS %@)",
            "自動更新", "paywall-renewal-terms", "設定の「サブスクリプション」で解約してください。"
        )).firstMatch
        let appFrame = app.frame
        let viewport = appFrame.divided(atDistance: paywall.frame.maxY - appFrame.minY, from: .minYEdge).remainder
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        for _ in 0..<4 {
            if renewal.exists {
                let frame = renewal.frame
                if !frame.isEmpty && viewport.contains(frame) { break }
            }
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(renewal.waitForExistence(timeout: 8), app.debugDescription)
        let renewalFrame = renewal.frame
        XCTAssertTrue(!renewalFrame.isEmpty && viewport.contains(renewalFrame), "Renewal terms must be fully visible")
        capture("paywall", theme: theme, when: renewal)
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
