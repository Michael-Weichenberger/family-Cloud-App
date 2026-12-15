<img src="bilder/kopf.png" alt="Family Cloud: Anmeldung, Ordner und Bilder der App">

# Family Cloud

Familienfotos liegen oft auf fünf Handys verteilt. Mit dieser iPhone-App legt die Familie gemeinsame Ordner an und jeder lädt seine Bilder hinein. Wer dazugehören soll, bekommt einen sechsstelligen Familiencode.

## Was die App kann

- Konto anlegen und anmelden, oder als Gast mit Familiencode beitreten
- Ordner anlegen und löschen, zum Beispiel für eine Taufe oder einen Geburtstag
- Bilder aus der Galerie oder direkt mit der Kamera hochladen
- Bilder groß ansehen, dazu erscheint ein zufälliges Zitat

<p>
<img src="ios-praxisprojekt-Michael-Weichenberger-main/FamilyCloudApp1.1/RegestrierungScreen.png" alt="Registrieren mit Familiencode" width="220">
<img src="ios-praxisprojekt-Michael-Weichenberger-main/FamilyCloudApp1.1/BilderDetailScreen.png" alt="Bild in der Großansicht" width="220">
</p>

## Zum Projekt

| | |
|---|---|
| **Anlass** | Praxisprojekt in meiner Weiterbildung zum App-Entwickler am Syntax Institut, November 2024 |
| **Ziel** | Eine App, in der eine Familie ihre Fotos gemeinsam sammelt |
| **Ergebnis** | App mit Anmeldung, Familiencode, Ordnern und Bildern in der Cloud |
| **Noch offen** | Einzelne Bilder löschen, Suche, schnellere Suche nach der eigenen Familie beim Anmelden |

## Technik

SwiftUI nach dem MVVM-Muster. Firebase übernimmt die Anmeldung (Authentication), die Daten (Firestore) und die Bilder (Storage). Die Zitate kommen von der QuoteSlate API.

## Selbst starten

1. Projekt laden: `git clone https://github.com/Michael-Weichenberger/family-Cloud-App.git`
2. In der [Firebase Console](https://console.firebase.google.com/) ein eigenes Projekt anlegen und dort Anmeldung per E-Mail, anonyme Anmeldung, Firestore und Storage einschalten.
3. Die Datei `GoogleService-Info.plist` in den Ordner `FamilyCloudApp1.1` legen. Sie gehört nicht ins Repository.
4. `FamilyCloudApp1.1.xcodeproj` in Xcode öffnen und starten.

---

Michael Weichenberger · [mw-itservices.de](https://mw-itservices.de)
