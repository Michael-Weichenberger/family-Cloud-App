import XCTest

/// Nimmt die Bildschirme der App hell und dunkel auf, um das Design zu prüfen.
/// Läuft nur, wenn `SHOT_DIR` gesetzt ist (über `TEST_RUNNER_SHOT_DIR` beim Aufruf von xcodebuild).
final class FamilyCloudShots: XCTestCase {
    private var app: XCUIApplication!
    private var directory: URL!
    private var prefix = ""

    override func setUp() {
        continueAfterFailure = false
    }

    override func tearDown() {
        XCUIDevice.shared.appearance = .light
    }

    func testBildschirme() throws {
        let path = (ProcessInfo.processInfo.environment["SHOT_DIR"] ?? "").trimmingCharacters(in: .whitespaces)
        try XCTSkipIf(path.isEmpty, "Kein Ordner für die Bilder angegeben")
        directory = URL(fileURLWithPath: path, isDirectory: true)

        for (name, appearance) in [("hell", XCUIDevice.Appearance.light), ("dunkel", .dark)] {
            XCUIDevice.shared.appearance = appearance
            prefix = name
            try guestTour()
            try registerTour()
        }
    }

    /// Als Gast in die Beispielfamilie: Anmeldung, Alben, Album, Foto, Melden, Einstellungen.
    private func guestTour() throws {
        launch()
        XCTAssertTrue(app.buttons["welcome.submit"].waitForExistence(timeout: 90))
        try shot("01-anmeldung")

        app.segmentedControls.buttons["Als Gast"].tap()
        type("Opa Karl", into: app.textFields["welcome.name"])
        type("sunn-y234", into: app.textFields["welcome.code"])
        app.buttons["welcome.terms"].tap()
        app.swipeDown()
        try shot("03-als-gast")
        app.buttons["welcome.submit"].tap()

        XCTAssertTrue(app.buttons["album.Omas 80. Geburtstag"].waitForExistence(timeout: 60))
        try shot("04-alben")

        app.buttons["album.Sommer am See"].tap()
        XCTAssertTrue(waitFor { self.app.buttons.matching(identifier: "photo.cell").count == 6 })
        try shot("05-album")

        app.buttons.matching(identifier: "photo.cell").firstMatch.tap()
        XCTAssertTrue(app.staticTexts["viewer.caption"].waitForExistence(timeout: 30))
        try shot("06-foto")

        app.buttons["viewer.report"].tap()
        XCTAssertTrue(app.buttons["Als anstößig melden"].waitForExistence(timeout: 30))
        try shot("07-melden")
        app.buttons["Abbrechen"].tap()
        XCTAssertTrue(waitFor { !self.app.buttons["Als anstößig melden"].exists })
        app.buttons["viewer.close"].tap()
        let back = app.navigationBars.buttons["BackButton"]
        XCTAssertTrue(back.waitForExistence(timeout: 30))
        back.tap()

        XCTAssertTrue(app.buttons["albums.settings"].waitForExistence(timeout: 30))
        app.buttons["albums.settings"].tap()
        XCTAssertTrue(app.staticTexts["settings.code"].waitForExistence(timeout: 30))
        try shot("08-einstellungen")
        app.buttons["settings.done"].tap()

        app.buttons["albums.add"].tap()
        XCTAssertTrue(app.textFields["name.field"].waitForExistence(timeout: 30))
        try shot("09-neues-album")
        app.terminate()
    }

    /// Als neues Konto: der Bildschirm zum Registrieren und die Wahl der Familie.
    private func registerTour() throws {
        launch()
        XCTAssertTrue(app.buttons["welcome.submit"].waitForExistence(timeout: 90))
        app.segmentedControls.buttons["Neu hier"].tap()
        type("Anna", into: app.textFields["welcome.name"])
        type("anna@example.com", into: app.textFields["welcome.email"])
        type("geheim123", into: app.secureTextFields["welcome.password"])
        app.buttons["welcome.submit"].tap()
        XCTAssertTrue(app.staticTexts["message.error"].waitForExistence(timeout: 30))
        app.swipeDown()
        try shot("02-neu-hier")
        app.buttons["welcome.terms"].tap()
        app.buttons["welcome.submit"].tap()
        XCTAssertTrue(app.textFields["setup.familyName"].waitForExistence(timeout: 30))
        // iOS bietet nach dem Anlegen an, das Passwort zu sichern. Der Hinweis gehört nicht zur App und verdeckt sie.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for later in [springboard.buttons["Später"], app.buttons["Später"], springboard.buttons["Not Now"]]
        where later.waitForExistence(timeout: 4) {
            later.tap()
            break
        }
        try shot("10-familie")
        app.terminate()
    }

    private func launch() {
        app = XCUIApplication()
        app.launchArguments = ["-demo", "-uitest"]
        app.launch()
    }

    /// Wartet kurz, bis Bilder geladen und Übergänge fertig sind, und legt das Bild ab.
    private func shot(_ name: String) throws {
        RunLoop.current.run(until: Date().addingTimeInterval(2))
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try data.write(to: directory.appendingPathComponent("\(prefix)-\(name).png"))
    }

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 30), "\(field)")
        for _ in 0..<4 {
            field.tap()
            if waitFor(timeout: 5, { (field.value(forKey: "hasKeyboardFocus") as? Bool) == true }) { break }
        }
        field.typeText(text)
    }

    private func waitFor(timeout: TimeInterval = 30, _ condition: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return condition()
    }
}
