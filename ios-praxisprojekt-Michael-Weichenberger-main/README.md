# Family Cloud App 📸

Die **Family Cloud App** ist eine SwiftUI-Anwendung, die es Familienmitgliedern ermöglicht, Bilder in der Cloud zu speichern und Ordner zu verwalten. Diese App nutzt Firebase für die Authentifizierung und Datenverwaltung sowie eine benutzerfreundliche Oberfläche für die Organisation von Familienbildern.

---

## **Design**
<p>
<img src="https://github.com/SI-Classroom-Batch-016/ios-praxisprojekt-Michael-Weichenberger/raw/main/FamilyCloudApp1.1/AnmeldungScreen.png" width="200">
<img src="https://github.com/SI-Classroom-Batch-016/ios-praxisprojekt-Michael-Weichenberger/raw/main/FamilyCloudApp1.1/OrnderScreen.png" width="200">
<img src="https://github.com/SI-Classroom-Batch-016/ios-praxisprojekt-Michael-Weichenberger/raw/main/FamilyCloudApp1.1/BilderScreen.png" width="200">
<img src="https://github.com/SI-Classroom-Batch-016/ios-praxisprojekt-Michael-Weichenberger/raw/main/FamilyCloudApp1.1/BilderDetailScreen.png" width="200">
</p>

---

## **Features ✨**

### **📁 Ordnerverwaltung**  
- Benutzer können Ordner erstellen, um Bilder effizient zu organisieren.  
- Die Ordner werden familienbasiert mit einem gemeinsamen `familyCode` gruppiert.  

### **🖼️ Bilder hochladen und anzeigen**  
- Unterstützung für das Hochladen von Bildern aus der Galerie oder Kamera.  
- Bilder werden in einer modernen und übersichtlichen Rasteransicht dargestellt.  

### **🔥 Firebase-Integration**  
- **Authentifizierung**: Anmeldung und Registrierung mit E-Mail und Passwort.  
- **Firestore-Datenbank**: Speicherung von Ordnern und Bildern in einer sicheren Cloud-Datenbank.  

### **🎨 Moderne SwiftUI-Benutzeroberfläche**  
- Konsistentes Farbschema für ein ansprechendes Design.  
- Nahtlose Navigation zwischen verschiedenen Ansichten.  

---

## **Technischer Aufbau 🛠️**

### **Projektaufbau**  
Die App verwendet das **MVVM**-Architekturmodell, das eine klare Trennung von Logik und UI ermöglicht.  
- **Model**: Enthält alle Daten- und Geschäftslogik, z.B. `ImageModel` und `FolderViewModel`.  
- **View**: Verwalten die Benutzeroberfläche, z.B. `HomeView`, `ImageView` und `ImageDetailView`.  
- **ViewModel**: Bindet die UI an die Daten und sorgt für die Kommunikation mit Firebase.  

### **Datenspeicherung**  
- **Firebase**: Die App nutzt Firebase für die Authentifizierung und das Speichern von Ordnern und Bildern in **Firestore**.  
- Der Vorteil von Firebase liegt in der einfachen Integration und der Synchronisation in Echtzeit über verschiedene Geräte hinweg.  

### **API Calls**  
- **QuoteSlate API**:  
  - **URL**: https://quoteslate.vercel.app/api/quotes/random  
  - Liefert zufällige englische Zitate, die in der App angezeigt werden können.  

### **3rd-Party Frameworks**  
- **Firebase SDK**: Wird für Authentifizierung und Firestore-Datenbankintegration verwendet.  
- **SwiftUIGrid**: Ein Framework, das eine einfache Rasteransicht für SwiftUI bietet.

---

## **Voraussetzungen 🛠️**

- **Software**:  
  - Xcode 14 oder neuer  
  - iOS 16 oder neuer  

- **Firebase-Projekt**:  
  - Aktivierte **Authentifizierung** (E-Mail und Passwort)  
  - **Firestore-Datenbank** für Ordner- und Bilderspeicherung  

---

## **Installation 🚀**

### **📥 Projekt klonen**  
```bash
git clone https://github.com/your-repository-url/family-cloud-app.git
cd family-cloud-app
```

### **⚙️ Firebase konfigurieren**
1. Gehe zur [Firebase Console](https://console.firebase.google.com/).
2. Erstelle ein neues Projekt oder wähle ein bestehendes.
3. Aktiviere **Authentifizierung** mit E-Mail und Passwort.
4. Erstelle eine Firestore-Datenbank und aktiviere sie.
5. Lade die **GoogleService-Info.plist** herunter und füge sie in dein Xcode-Projekt ein.

### **📦 Pods installieren**
Falls du CocoaPods verwendest, installiere die Abhängigkeiten:

```bash
pod install
```

Öffne anschließend die `.xcworkspace`-Datei in Xcode.

---

## **▶️ Build und Start**
1. Öffne das Projekt in Xcode.
2. Wähle ein Zielgerät oder einen Simulator aus.
3. Drücke `Cmd + R`, um die App auszuführen.

---

## **Struktur 📂**
- **Model**
  - `ImageModel`: Verwaltung hochgeladener Bilder.
  - `FolderViewModel`: Verknüpfung zwischen der UI und Firebase-Daten.
  
- **View**
  - `HomeView`: Rasteransicht aller Ordner.
  - `ImageView`: Rasteransicht der Bilder in einem Ordner.
  - `ImageDetailView`: Detailansicht eines Bildes.

---

## **Technologien und Frameworks 🛠️**
- **SwiftUI**: Für die Benutzeroberfläche.
- **Firebase**:
  - **Authentication**: Nutzeranmeldung und -registrierung.
  - **Firestore**: Speicherung von Ordnern und Bildern.
- **Combine**: Asynchrone Datenverarbeitung.
  
---

## **API-Integration 🌐**
- **QuoteSlate API**:
  - **URL**: https://quoteslate.vercel.app/api/quotes/random
  - Liefert zufällige englische Zitate.

---

## **3rd-Party Frameworks 📦**
- **Firebase SDK**: Für Authentifizierung und Firestore-Integration.
- **SwiftUIGrid**: Ein Framework zur einfachen Implementierung einer Rasteransicht in SwiftUI.

---

## **Autor 🧑‍💻**
Erstellt von Weichenberger Michael.  
Falls du Fragen oder Feedback hast, zögere nicht, mich zu kontaktieren!

---

## **Ausblick 🔮**
Geplante Features:
- StoryFunktion( 24 Stunden ) 
- Verbesserung der Bildkompression und Upload-Optimierung.
- Integration von Cloud-Backup für Daten und Bilder.
- Erweiterte Suchfunktion für Ordner und Bilder.
- Löschfunktion für einzelne Bilder 
