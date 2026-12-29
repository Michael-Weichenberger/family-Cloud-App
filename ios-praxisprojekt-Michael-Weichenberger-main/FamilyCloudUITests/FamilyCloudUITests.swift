import XCTest

/// Spielt die App im Demo-Modus durch, so wie ein Mensch sie bedienen würde.
final class FamilyCloudUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
    }

    func testGanzerAblauf() {
        // Registrieren
        app.segmentedControls.buttons["Neu hier"].tap()
        type("Anna", into: app.textFields["welcome.name"])
        type("anna@example.com", into: app.textFields["welcome.email"])
        type("geheim123", into: app.secureTextFields["welcome.password"])

        // Ohne Zustimmung zu den Nutzungsbedingungen gibt es kein Konto
        let terms = app.buttons["welcome.terms"]
        XCTAssertEqual(terms.value as? String, "nicht zugestimmt", "Die Zustimmung muss anfangs aus sein")
        app.buttons["welcome.submit"].tap()
        XCTAssertTrue(app.staticTexts["message.error"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["message.error"].label.contains("Nutzungsbedingungen"))
        XCTAssertFalse(app.textFields["setup.familyName"].exists)
        terms.tap()
        XCTAssertEqual(terms.value as? String, "zugestimmt")
        app.buttons["welcome.submit"].tap()

        // Familie gründen
        let familyName = app.textFields["setup.familyName"]
        XCTAssertTrue(familyName.waitForExistence(timeout: 30))
        type("Meier", into: familyName)
        app.buttons["setup.create"].tap()
        XCTAssertTrue(app.navigationBars["Meier"].waitForExistence(timeout: 30))

        // Album anlegen
        app.buttons["albums.addFirst"].tap()
        type("Taufe", into: app.textFields["name.field"])
        app.buttons["name.save"].tap()
        let album = app.buttons["album.Taufe"]
        XCTAssertTrue(album.waitForExistence(timeout: 30))
        album.tap()

        // Zwei Fotos hinzufügen
        XCTAssertTrue(app.staticTexts["Noch keine Fotos"].waitForExistence(timeout: 30))
        for expected in 1...2 {
            app.buttons["photos.add"].tap()
            app.buttons["photos.addSample"].tap()
            XCTAssertTrue(waitForCount(app.buttons.matching(identifier: "photo.cell"), expected))
        }

        // Foto ansehen und löschen
        app.buttons.matching(identifier: "photo.cell").firstMatch.tap()
        XCTAssertTrue(app.staticTexts["viewer.caption"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["viewer.caption"].label.contains("Anna"))
        app.buttons["viewer.report"].tap()
        app.buttons["Als anstößig melden"].tap()
        XCTAssertTrue(app.alerts["Danke für die Meldung"].waitForExistence(timeout: 30))
        app.alerts.buttons["OK"].tap()
        app.buttons["viewer.delete"].tap()
        app.buttons["Foto löschen"].tap()
        closeViewer()
        XCTAssertTrue(waitForCount(app.buttons.matching(identifier: "photo.cell"), 1))

        // Zurück: Das Album zeigt die neue Anzahl
        goBack()
        XCTAssertTrue(album.waitForExistence(timeout: 30))
        XCTAssertTrue(waitFor { album.label.contains("1 Foto") }, album.label)

        // Album löschen, mit Rückfrage
        album.press(forDuration: 1.2)
        app.buttons["Löschen"].tap()
        app.buttons["Album löschen"].tap()
        XCTAssertTrue(app.staticTexts["Noch kein Album"].waitForExistence(timeout: 30))

        // Der Einladungscode steht in den Einstellungen, dann abmelden
        app.buttons["albums.settings"].tap()
        let code = app.staticTexts["settings.code"]
        XCTAssertTrue(code.waitForExistence(timeout: 30))
        XCTAssertNotNil(code.label.range(of: "[A-Z2-9]{4}-[A-Z2-9]{4}$", options: .regularExpression), code.label)
        app.buttons["settings.signOut"].tap()
        XCTAssertTrue(app.buttons["welcome.submit"].waitForExistence(timeout: 30))

        // Wieder anmelden: Die Familie ist sofort da
        type("anna@example.com", into: app.textFields["welcome.email"])
        type("geheim123", into: app.secureTextFields["welcome.password"])
        app.buttons["welcome.submit"].tap()
        XCTAssertTrue(app.navigationBars["Meier"].waitForExistence(timeout: 30))
    }

    func testBeitretenMitCode() {
        app.segmentedControls.buttons["Als Gast"].tap()
        type("Opa Karl", into: app.textFields["welcome.name"])
        app.buttons["welcome.terms"].tap()

        // Ein falscher Code wird abgelehnt
        type("zzzz-zzzz", into: app.textFields["welcome.code"])
        app.buttons["welcome.submit"].tap()
        XCTAssertTrue(app.staticTexts["message.error"].waitForExistence(timeout: 30))

        // Der richtige führt in die Beispielfamilie
        clear(app.textFields["welcome.code"])
        type("sunn-y234", into: app.textFields["welcome.code"])
        app.buttons["welcome.submit"].tap()
        XCTAssertTrue(app.navigationBars["Familie Sonnenschein"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["album.Sommer am See"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["album.Omas 80. Geburtstag"].exists)

        // Album öffnen, Foto ansehen
        app.buttons["album.Sommer am See"].tap()
        XCTAssertTrue(waitForCount(app.buttons.matching(identifier: "photo.cell"), 6))
        app.buttons.matching(identifier: "photo.cell").firstMatch.tap()
        XCTAssertTrue(app.staticTexts["viewer.caption"].waitForExistence(timeout: 30))
        closeViewer()
        goBack()

        // In den Einstellungen steht der Gast unter den Mitgliedern
        app.buttons["albums.settings"].tap()
        XCTAssertTrue(app.staticTexts["Opa Karl"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["Oma Helga"].exists)
        XCTAssertFalse(app.buttons["settings.deleteAccount"].exists, "Gäste haben kein Konto zu löschen")
        app.buttons["settings.signOut"].tap()
        app.buttons["Trotzdem abmelden"].tap()
        XCTAssertTrue(app.buttons["welcome.submit"].waitForExistence(timeout: 30))
    }

    // MARK: Hilfen

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 30), "\(field)")
        focus(field)
        field.typeText(text)
    }

    /// Tippt das Feld an und wartet, bis die Tastatur wirklich bei ihm ist.
    private func focus(_ field: XCUIElement) {
        for _ in 0..<4 {
            field.tap()
            if waitFor(timeout: 5, { (field.value(forKey: "hasKeyboardFocus") as? Bool) == true }) { return }
        }
    }

    private func closeViewer() {
        let close = app.buttons["viewer.close"]
        close.tap()
        XCTAssertTrue(waitFor { !close.exists }, "Die Fotoansicht ist noch offen")
    }

    private func goBack() {
        let back = app.navigationBars.buttons["BackButton"]
        XCTAssertTrue(back.waitForExistence(timeout: 30), app.navigationBars.buttons.debugDescription)
        back.tap()
        XCTAssertTrue(app.buttons["albums.settings"].waitForExistence(timeout: 30))
    }

    private func clear(_ field: XCUIElement) {
        focus(field)
        let length = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: length))
    }

    private func waitFor(timeout: TimeInterval = 30, _ condition: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return condition()
    }

    private func waitForCount(_ query: XCUIElementQuery, _ count: Int) -> Bool {
        waitFor { query.count == count }
    }
}
