# Family Cloud

Familienfotos liegen oft auf fünf Handys verteilt. Mit dieser iPhone-App legt die Familie gemeinsame Alben an und jeder lädt seine Bilder hinein. Wer dazugehören soll, bekommt den Einladungscode der Familie.

<p>
<img src="bilder/anmeldung.png" alt="Anmeldung mit den drei Wegen Anmelden, Neu hier und Als Gast" width="200">
<img src="bilder/alben.png" alt="Die Alben der Familie als Raster mit Titelbildern" width="200">
<img src="bilder/album.png" alt="Ein Album mit Fotos im Dreierraster" width="200">
<img src="bilder/foto.png" alt="Ein Foto in der Großansicht mit Teilen und Löschen" width="200">
<img src="bilder/einstellungen.png" alt="Einstellungen mit Einladungscode und Mitgliedern" width="200">
</p>

## Was die App kann

- Konto anlegen, danach eine Familie gründen oder mit Einladungscode einer beitreten
- Als Gast ohne Konto beitreten, nur mit Name und Einladungscode
- Angemeldet bleiben, Passwort zurücksetzen, abmelden, Konto löschen
- Alben anlegen, umbenennen und löschen, gelöscht wird erst nach Rückfrage
- Mehrere Fotos auf einmal aus der Mediathek hochladen oder direkt mit der Kamera aufnehmen
- Fotos groß ansehen, durchblättern, vergrößern, teilen und einzeln löschen
- Einladungscode kopieren oder weitergeben, Mitglieder der Familie sehen
- Fotos als anstößig melden, die Meldung geht an den Betreiber
- Zustimmung zu den [Nutzungsbedingungen](NUTZUNGSBEDINGUNGEN.md) vor dem Anlegen eines Kontos oder dem Beitritt als Gast
- Löscht das letzte Mitglied sein Konto, verschwinden auch die Familie und ihre Fotos
- [Datenschutzerklärung](DATENSCHUTZ.md) in der App verlinkt
- Helles und dunkles Erscheinungsbild

## Zum Projekt

| | |
|---|---|
| **Anlass** | Praxisprojekt in meiner Weiterbildung zum App-Entwickler am Syntax Institut, November 2024 |
| **Ziel** | Eine App, in der eine Familie ihre Fotos gemeinsam sammelt |
| **Stand** | Ende 2026 neu aufgebaut: neuer Datenaufbau, Zugriffsregeln, Tests und eine neue Oberfläche |
| **Noch offen** | Suche, Videos, Hinweise bei neuen Fotos |

## Aufbau

Die App besteht aus zwei Teilen.

- **`FamilyCore`** ist ein Swift-Paket mit der ganzen Logik: Datenmodell, Einladungscodes, Eingabeprüfung, Bildverkleinerung und die Zustände für Anmeldung, Alben und Fotos. Es kennt Firebase nicht und spricht nur mit dem Protokoll `FamilyBackend`.
- **`FamilyCloudApp1.1`** enthält die Oberfläche in SwiftUI und `FirebaseBackend`, die Anbindung an Firebase Authentication, Firestore und Storage.

Jedes Foto wird vor dem Hochladen verkleinert und zusätzlich als Vorschaubild gespeichert. Das Raster lädt nur die Vorschaubilder.

### Demo-Modus

Liegt keine `GoogleService-Info.plist` im Projekt, startet die App im Demo-Modus: mit einer Beispielfamilie im Arbeitsspeicher, ohne Server und ohne Konto. So lässt sie sich sofort im Simulator ausprobieren. Die Beispielfotos im Ordner `DemoFotos` sind KI-generiert. Der Einladungscode der Beispielfamilie steht auf dem Anmeldebildschirm. Nach dem Beenden der App ist alles wieder weg.

### So liegen die Daten in Firebase

| Ort | Inhalt |
|---|---|
| `users/{uid}` | Name, E-Mail und die Familie des Nutzers |
| `invites/{code}` | Verweis vom Einladungscode auf die Familie |
| `families/{id}` | Name und Einladungscode |
| `families/{id}/members/{uid}` | Wer dazugehört |
| `families/{id}/albums/{albumId}` | Name, Anzahl der Fotos, Titelbild |
| `families/{id}/albums/{albumId}/photos/{photoId}` | Pfade der Bilddateien, wer es hochgeladen hat |
| Storage `families/{id}/albums/{albumId}/` | Die Bilddateien und ihre Vorschaubilder |

Die Regeln in `firebase/` lassen nur Mitglieder an die Daten ihrer Familie. Beitreten kann nur, wer den Einladungscode vorlegt. Einladungscodes lassen sich nachschlagen, aber nicht auflisten.

## Selbst starten

**Zum Ausprobieren** reicht Xcode:

1. Projekt laden: `git clone https://github.com/Michael-Weichenberger/family-Cloud-App.git`
2. `ios-praxisprojekt-Michael-Weichenberger-main/FamilyCloudApp1.1.xcodeproj` öffnen, das Schema `FamilyCloud` wählen und starten. Die App läuft im Demo-Modus.

**Mit eigenem Firebase-Projekt:**

1. In der [Firebase Console](https://console.firebase.google.com/) ein Projekt anlegen und dort Anmeldung per E-Mail, anonyme Anmeldung, Firestore und Storage einschalten. Storage braucht bei Firebase inzwischen den Blaze-Tarif.
2. Eine iOS-App mit der Bundle-ID des Projekts hinzufügen und die Datei `GoogleService-Info.plist` in den Ordner `FamilyCloudApp1.1` legen. Sie gehört nicht ins Repository und steht in der `.gitignore`.
3. Die Regeln einspielen. Ohne sie bleiben die Daten entweder gesperrt oder für alle offen:

   ```bash
   cd firebase
   firebase deploy --only firestore:rules,storage --project <deine-projekt-id>
   ```

4. In Xcode starten.

## Tests

Die Logik läuft ohne Simulator:

```bash
cd ios-praxisprojekt-Michael-Weichenberger-main/FamilyCore
swift test
```

Ein Belastungstest (`LoadTests`) legt dreimal hintereinander 15 Familien an, lädt in jede 15 Leute ein, lässt jeden 10 Fotos hochladen und prüft, dass keine Familie an die Daten einer anderen kommt.

Zwei Oberflächentests spielen die App im Demo-Modus durch: registrieren, Familie gründen, Album anlegen, Fotos hinzufügen und löschen, abmelden, wieder anmelden, und als Gast mit Code beitreten.

```bash
cd ios-praxisprojekt-Michael-Weichenberger-main
xcodebuild test -project FamilyCloudApp1.1.xcodeproj -scheme FamilyCloud -destination 'platform=iOS Simulator,name=iPhone 17'
```

Ein dritter Oberflächentest (`FamilyCloudLiveTests`) spielt denselben Weg gegen ein echtes Firebase-Projekt durch: Konto anlegen, Familie gründen, Album anlegen, Fotos hochladen, ansehen und löschen, als Gast mit Code beitreten, neu anmelden und das Konto wieder löschen. Er läuft nur, wenn die `GoogleService-Info.plist` im Projekt liegt und ein Testpasswort mitgegeben wird. Sonst wird er übersprungen.

```bash
TEST_RUNNER_FAMILY_LIVE_PASSWORD='<testpasswort>' xcodebuild test -project FamilyCloudApp1.1.xcodeproj -scheme FamilyCloud -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:FamilyCloudUITests/FamilyCloudLiveTests
```

Der Test legt ein Konto mit zufälliger Adresse an und löscht es am Ende wieder. Die Testfamilie bleibt in Firestore stehen und muss von Hand entfernt werden.

---

Michael Weichenberger · [mw-itservices.de](https://mw-itservices.de)
