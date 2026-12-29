import XCTest

/// Spielt die App gegen das echte Firebase-Projekt durch.
///
/// Läuft nur, wenn ein Passwort für das Testkonto mitgegeben wird, sonst wird der Test
/// übersprungen:
///
///     TEST_RUNNER_FAMILY_LIVE_PASSWORD=… xcodebuild test -only-testing:FamilyCloudUITests/FamilyCloudLiveTests …
///
/// Der Test legt ein Konto mit zufälliger Adresse an und löscht es am Ende wieder.
/// Fotos lädt er nicht hoch, dafür braucht das Projekt freigeschalteten Storage.
final class FamilyCloudLiveTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func testEchterAblauf() throws {
        guard let password = ProcessInfo.processInfo.environment["FAMILY_LIVE_PASSWORD"], password.count >= 8 else {
            throw XCTSkip("Kein Passwort für das Testkonto mitgegeben")
        }
        let email = "familycloud-test-\(UUID().uuidString.prefix(8).lowercased())@example.com"
        app.launchArguments = ["-uitest"]
        app.launch()
        XCTAssertFalse(app.staticTexts["welcome.demo"].exists, "Die App läuft im Demo-Modus, die Firebase-Konfiguration fehlt")

        // Ein Konto aus einem abgebrochenen Lauf kann noch angemeldet sein
        let modes = app.segmentedControls.firstMatch
        if !modes.waitForExistence(timeout: 60) {
            if app.buttons["albums.settings"].exists {
                tap(app.buttons["albums.settings"])
                XCTAssertTrue(app.buttons["settings.signOut"].waitForExistence(timeout: 30))
                tap(app.buttons["settings.signOut"])
            } else if app.buttons["Abmelden"].exists {
                tap(app.buttons["Abmelden"])
            }
        }
        XCTAssertTrue(modes.waitForExistence(timeout: 60), errorText())

        // Konto anlegen
        tap(app.segmentedControls.buttons["Neu hier"])
        tap(app.buttons["welcome.terms"])
        type("Testkonto", into: app.textFields["welcome.name"])
        type(email, into: app.textFields["welcome.email"])
        type(password + "\n", into: app.secureTextFields["welcome.password"])
        dismissPasswordPrompt()

        // Familie gründen
        let familyName = app.textFields["setup.familyName"]
        XCTAssertTrue(familyName.waitForExistence(timeout: 60), errorText())
        type("Livetest\n", into: familyName)
        XCTAssertTrue(app.navigationBars["Livetest"].waitForExistence(timeout: 60), errorText())

        // Album anlegen
        tap(app.buttons["albums.addFirst"])
        type("Probe", into: app.textFields["name.field"])
        tap(app.buttons["name.save"])
        let album = app.buttons["album.Probe"]
        XCTAssertTrue(album.waitForExistence(timeout: 60), errorText())

        // Zwei Fotos hochladen, eines ansehen und wieder löschen
        let cells = app.buttons.matching(identifier: "photo.cell")
        tap(album)
        XCTAssertTrue(app.staticTexts["Noch keine Fotos"].waitForExistence(timeout: 60), errorText())
        for expected in 1...2 {
            tap(app.buttons["photos.add"])
            tap(app.buttons["photos.addSample"])
            XCTAssertTrue(waitFor(timeout: 120) { cells.count == expected }, "Foto \(expected) fehlt. \(errorText())")
        }
        tap(cells.firstMatch)
        XCTAssertTrue(app.staticTexts["viewer.caption"].waitForExistence(timeout: 60), errorText())
        XCTAssertTrue(app.staticTexts["viewer.caption"].label.contains("Testkonto"))
        tap(app.buttons["viewer.report"])
        tap(app.buttons["Als anstößig melden"])
        XCTAssertTrue(app.alerts["Danke für die Meldung"].waitForExistence(timeout: 60), errorText())
        tap(app.alerts.buttons["OK"])
        tap(app.buttons["viewer.delete"])
        tap(app.buttons["Foto löschen"])
        closeViewerIfOpen()
        XCTAssertTrue(waitFor(timeout: 60) { cells.count == 1 }, errorText())
        goBack()
        XCTAssertTrue(waitFor(timeout: 60) { album.label.contains("1 Foto") }, album.label)

        // Einladungscode merken, abmelden
        tap(app.buttons["albums.settings"])
        let codeLabel = app.staticTexts["settings.code"]
        XCTAssertTrue(codeLabel.waitForExistence(timeout: 30))
        let label = codeLabel.label
        guard let range = label.range(of: "[A-Z2-9]{4}-[A-Z2-9]{4}$", options: .regularExpression) else {
            return XCTFail("Kein Einladungscode: \(label)")
        }
        let code = String(label[range])
        tap(app.buttons["settings.signOut"])
        XCTAssertTrue(app.buttons["welcome.submit"].waitForExistence(timeout: 60))

        // Ein Gast tritt mit dem Code bei und sieht das Album
        tap(app.segmentedControls.buttons["Als Gast"])
        tap(app.buttons["welcome.terms"])
        type("Gast", into: app.textFields["welcome.name"])
        type(code + "\n", into: app.textFields["welcome.code"])
        XCTAssertTrue(app.navigationBars["Livetest"].waitForExistence(timeout: 60), errorText())
        XCTAssertTrue(album.waitForExistence(timeout: 60))
        tap(app.buttons["albums.settings"])
        XCTAssertTrue(app.staticTexts["Testkonto"].waitForExistence(timeout: 30))
        tap(app.buttons["settings.signOut"])
        tap(app.buttons["Trotzdem abmelden"])
        XCTAssertTrue(app.buttons["welcome.submit"].waitForExistence(timeout: 60))

        // Wieder mit dem Konto anmelden: Familie und Album kommen vom Server zurück
        tap(app.segmentedControls.buttons["Anmelden"])
        type(email, into: app.textFields["welcome.email"])
        type(password + "\n", into: app.secureTextFields["welcome.password"])
        dismissPasswordPrompt()
        XCTAssertTrue(app.navigationBars["Livetest"].waitForExistence(timeout: 60), errorText())
        XCTAssertTrue(album.waitForExistence(timeout: 60))

        // Das Foto kommt nach dem Neuanmelden wieder vom Server und lässt sich löschen
        tap(album)
        XCTAssertTrue(waitFor(timeout: 120) { cells.count == 1 }, errorText())
        tap(cells.firstMatch)
        tap(app.buttons["viewer.delete"])
        tap(app.buttons["Foto löschen"])
        closeViewerIfOpen()
        XCTAssertTrue(app.staticTexts["Noch keine Fotos"].waitForExistence(timeout: 60), errorText())
        goBack()

        // Aufräumen: Das Testkonto wird wieder gelöscht. Das Album-Löschen prüft der Demo-Test.
        tap(app.buttons["albums.settings"])
        let delete = app.buttons["settings.deleteAccount"]
        XCTAssertTrue(delete.waitForExistence(timeout: 30))
        tap(delete)
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "Konto löschen", "settings.deleteAccount")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 30))
        tap(confirm)
        XCTAssertTrue(app.buttons["welcome.submit"].waitForExistence(timeout: 60), errorText())

        // Mit dem letzten Mitglied ist die Familie verschwunden: Der Code gilt nicht mehr
        tap(app.segmentedControls.buttons["Als Gast"])
        tap(app.buttons["welcome.terms"])
        type("Nachzügler", into: app.textFields["welcome.name"])
        type(code + "\n", into: app.textFields["welcome.code"])
        let message = app.staticTexts["message.error"]
        XCTAssertTrue(message.waitForExistence(timeout: 60), "Der alte Code wurde noch angenommen")
        XCTAssertTrue(message.label.contains("Einladungscode gibt es nicht"), message.label)
    }

    // MARK: Hilfen

    /// Tippt erst, wenn das Element da und wirklich antippbar ist. Bleibt es laut XCUITest
    /// verdeckt, geht der Tipper über die Koordinate.
    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 60), "\(element) fehlt. \(errorText())")
        // „Passwort sichern?" kommt manchmal erst Sekunden nach dem Anmelden und verdeckt dann alles.
        for _ in 0..<3 where !waitFor(timeout: 6, { element.isHittable }) {
            let later = app.buttons["Später"]
            if later.exists { later.tap() }
        }
        if element.isHittable {
            element.tap()
        } else {
            element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }

    /// iOS fragt nach dem Anmelden manchmal, ob es das Passwort sichern soll. Der Dialog
    /// schluckt sonst die nächste Eingabe.
    private func dismissPasswordPrompt() {
        let later = app.buttons["Später"]
        if later.waitForExistence(timeout: 20) { later.tap() }
    }

    /// Nach dem Löschen des letzten Fotos schließt sich die Ansicht von selbst, sonst bleibt sie offen.
    private func closeViewerIfOpen() {
        let close = app.buttons["viewer.close"]
        if waitFor(timeout: 5, { !close.exists }) { return }
        if close.exists, close.isHittable { close.tap() }
        XCTAssertTrue(waitFor { !close.exists }, "Die Fotoansicht ist noch offen")
    }

    private func goBack() {
        tap(app.navigationBars.buttons["BackButton"])
        XCTAssertTrue(app.buttons["albums.settings"].waitForExistence(timeout: 30))
    }

    private func errorText() -> String {
        let message = app.staticTexts["message.error"]
        if message.exists { return "Fehlermeldung der App: \(message.label)" }
        let lines = app.debugDescription.split(separator: "\n")
            .filter { $0.contains("StaticText") || $0.contains("TextField") || $0.contains("Button") || $0.contains("Activity") }
            .prefix(20).map { $0.trimmingCharacters(in: .whitespaces) }
        return "keine Fehlermeldung sichtbar. Auf dem Bildschirm: \(lines.joined(separator: " | "))"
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
