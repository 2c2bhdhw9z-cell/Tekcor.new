import XCTest

/// Photographs every main screen in Light and Dark, so the screens are checked before a
/// build is handed over (rule 49). The app runs in demo mode: no GitHub, no keys, no network.
final class ScreenshotTests: XCTestCase {
    /// The screens, and the launch argument that opens each one.
    private let screens: [(name: String, screen: String)] = [
        ("signin", "signin"),
        ("keys", "keys"),
        ("cap", "cap"),
        ("limits", "limits"),
        ("home", "home"),
        ("workspace-preview", "workspace"),
        ("workspace-chat", "workspaceChat"),
        ("workspace-plan", "workspacePlan"),
        ("workspace-canvas", "workspaceCanvas"),
        ("settings", "settings"),
        ("colour", "colour"),
    ]

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testEveryScreenInLightAndDark() {
        for appearance in ["light", "dark"] {
            for screen in screens {
                let app = XCUIApplication()
                app.launchArguments = ["-demo", "-screen", screen.screen, "-appearance", appearance]
                app.launch()

                XCTAssertTrue(app.staticTexts.firstMatch.waitForExistence(timeout: 30),
                              "The \(screen.name) screen never drew.")

                // Let a sheet finish sliding up, or the first frame settle.
                Thread.sleep(forTimeInterval: needsSettling(screen.name) ? 1.4 : 0.8)

                let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                attachment.name = "\(screen.name)-\(appearance)"
                attachment.lifetime = .keepAlways
                add(attachment)

                app.terminate()
            }
        }
    }

    private func needsSettling(_ name: String) -> Bool {
        ["settings", "colour", "workspace-preview", "workspace-chat"].contains(name)
    }
}
