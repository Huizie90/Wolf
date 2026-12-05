# Wolf Spot — startproject

Dit is een eerste cross-platform startproject voor Android en iOS, met een Firebase-backend en eenvoudige beheerderspagina.

## Wat zit erin
- Flutter-app met kaart (OpenStreetMap), GPS en foto-opname.
- Melders krijgen bij eerste start een anoniem Firebase-account; waarnemingen worden als `pending` ingestuurd.
- Beheerpagina om meldingen goed/af te keuren.
- Cloud Function plant publicatie 30 minuten na goedkeuring.
- Publieke kaart leest uitsluitend `publicReports`.
- Publieke coördinaten worden afgerond om kwetsbare locaties niet exact te tonen.

## Benodigd
- Flutter SDK
- Node.js 20+
- Firebase-project met Firestore, Storage, Authentication en Cloud Functions (Blaze-plan kan nodig zijn voor Cloud Functions).
- Android Studio en/of Xcode voor builds.

## Installatie
0. Voer eenmalig `bash setup.sh` uit (maakt `android/` en `ios/` aan en zet camera-/locatiepermissies).
1. Installeer Flutter en Firebase CLI.
2. Maak een Firebase-project aan.
3. Voer in de projectmap uit:
   ```bash
   flutter pub get
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Dit genereert `lib/firebase_options.dart`.
4. Activeer Firestore, Storage en Authentication in Firebase Console.
5. Zet de regels uit `firestore.rules` en `storage.rules` in Firebase.
6. Installeer functies:
   ```bash
   cd functions
   npm install
   npm run build
   cd ..
   firebase deploy --only firestore,storage,functions
   ```
7. Vul de Firebase webconfig in `admin/index.html` en deploy hosting:
   ```bash
   firebase deploy --only hosting
   ```
8. Start de app:
   ```bash
   flutter run
   ```

## Belangrijke vervolgstappen vóór publieke lancering
Dit is een ontwikkelstart, geen productieklare app. Laat vóór publicatie het volgende afmaken en testen:
- Moderator custom claims (`moderator: true`) toekennen met `cd functions && npm install && node scripts/set-moderator.mjs <e-mail>`; alleen deze accounts kunnen meldingen lezen/beoordelen.
- App Check, misbruikbeperking, rate limits en moderator-rollen via custom claims.
- Beveiligde foto-upload en privacy-/retentiebeleid.
- Pushmeldingen met geohash/radiusselectie en gebruikersinstelbare straal (bijv. 2, 5, 10, 20 of 50 km).
- Achtergrondlocatie alleen indien strikt noodzakelijk; standaard locatie alleen tijdens gebruik.
- Robuuste GPS-validatie, duplicaatdetectie en metadata-/fotocontrole.
- Moderatie-auditlog, bezwaarproces en verwijderverzoeken.
- Apple/Google store-assets, privacyverklaring en toestemmingsteksten.

## Publicatieregel
De Cloud Function zet een melding pas 30 minuten na `approved` in `publicReports`. De app toont op de openbare kaart uitsluitend documenten uit die collectie. Pushmeldingen zijn nog niet geactiveerd; daarvoor moet eerst de radiusselectie en gebruikersvoorkeuren veilig worden geïmplementeerd.

## Veiligheid en dierenwelzijn
Toon nooit de exacte GPS-locatie publiek. Overweeg een grotere vervaging of alleen een gebied/plaatsnaam, zeker bij nesten, rustplaatsen of kwetsbare natuurgebieden.
