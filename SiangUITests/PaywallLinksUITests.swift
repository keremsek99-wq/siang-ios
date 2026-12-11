import XCTest

/// Drives the paywall the way App Review checks it: scroll to the legal links, open Terms of Use,
/// come back, open the Privacy Policy. CI records the simulator screen while this runs.
final class PaywallLinksUITests: XCTestCase {
    func testPaywallShowsWorkingLegalLinks() throws {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments = ["-shot", "paywall"]
        app.launch()
        sleep(3)

        let terms = app.descendants(matching: .any).matching(identifier: "Terms of Use (EULA)").firstMatch
        let privacy = app.descendants(matching: .any).matching(identifier: "Privacy Policy").firstMatch
        XCTAssertTrue(terms.waitForExistence(timeout: 10))

        var swipes = 0
        while !terms.isHittable && swipes < 6 {
            app.swipeUp()
            swipes += 1
        }
        sleep(2)

        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        terms.tap()
        XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 20))
        sleep(9)

        app.activate()
        sleep(2)
        while !privacy.isHittable && swipes < 12 {
            app.swipeUp()
            swipes += 1
        }
        privacy.tap()
        XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 20))
        sleep(9)

        app.activate()
        sleep(2)
    }
}
