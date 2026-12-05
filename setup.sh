#!/usr/bin/env bash
# Eenmalig: maakt de android/ en ios/ mappen aan en voegt de benodigde permissies toe.
set -e
flutter create --org nl.wolfspot --project-name wolf_spot --platforms=android,ios .
flutter pub get

MANIFEST=android/app/src/main/AndroidManifest.xml
if ! grep -q ACCESS_FINE_LOCATION "$MANIFEST"; then
  sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <uses-permission android:name="android.permission.CAMERA"/>\n    <application|' "$MANIFEST"
fi

PLIST=ios/Runner/Info.plist
if ! grep -q NSLocationWhenInUseUsageDescription "$PLIST"; then
  sed -i 's|</dict>\s*</plist>||' "$PLIST"
  cat >> "$PLIST" <<'PL'
	<key>NSLocationWhenInUseUsageDescription</key>
	<string>Wolf Spot gebruikt je locatie om een waarneming te melden en de kaart te centreren.</string>
	<key>NSCameraUsageDescription</key>
	<string>Wolf Spot gebruikt de camera om een foto van de waarneming te maken.</string>
	<key>NSPhotoLibraryUsageDescription</key>
	<string>Nodig om een gemaakte foto te kunnen bijvoegen.</string>
</dict>
</plist>
PL
fi
echo "Klaar. Volgende stap: flutterfire configure"
