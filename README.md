# Floware Order: the customer ordering app (Flutter, Android + iOS)

Customers and chefs order straight into **Floware AI**, which exports to **Sysware**. One code base makes both the
Android and the iOS app. You work on it in **VS Code**.

## What's in the app

| Home card | What it does |
|---|---|
| 🛒 **Browse & order** | Every product by Sysware category, with search. Each product shows its size ("1 Box = 5 Kg"), **Box / Split** choice with the customer's own price, a quantity stepper, a note per line and a ⭐ favourite star |
| 🔁 **Reorder** | The customer's app orders from the last 14 days. **Reorder & edit** loads one into the basket to change and send |
| 💬 **Quick chat** | Looks like WhatsApp. Type a product and tap a suggestion to add it, or type the whole order ("2 box tomatoes, 5kg onions") and the phone reads it. **Smart read** asks the AI; 🎤 sends a voice note |
| ⭐ **Favourites** | Starred products (shared by all logins of that customer) |
| 📋 **Bought before** | Products this customer orders most, from every channel (email, WhatsApp, app), with "last time 3" |
| 📦 **My orders** | Status Received > Checked > Confirmed (Sysware ref), order again, orders waiting for signal |
| 📞 Need help | Call / email buttons (from Settings > Mobile App) |

Basket: change quantity, box/split and notes, pick the **delivery day** (the cut-off time is checked), add a note for
the whole order, **Send order**. With no signal, the order is saved on the phone and sent automatically later, never twice.

Sign in: **company code** once, then **user name + password**, or **Scan QR code** (from Settings > Mobile App).

## 1. Open it (VS Code on your PC)

You already have Flutter (`C:\Users\...\flutter`) and Android Studio. In VS Code install the **Flutter** extension.

1. Unzip this folder, e.g. to `C:\Projects\floware_order`.
2. Open the folder in VS Code, then open a terminal (Ctrl+`) and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\setup.ps1
   ```
   This makes the Android/iOS project files (your code and `AndroidManifest.xml` are kept), downloads the packages
   and makes the app icon from your logo.
3. Plug in an Android phone with **USB debugging** on (or start an emulator from Android Studio), then run:
   ```powershell
   flutter run
   ```
4. On the phone: company code `WILLIAMS` (Settings > Mobile App shows it), then a login you created there.

> **Server address**: `lib/config.dart` > `directoryUrl` is `https://flowareai.co.uk/FLOWARENEW/mobile/v1/directory`.
> Change it if the new Floware site lives somewhere else.

If `flutter pub get` complains about package versions (Flutter moves fast), run `flutter pub upgrade --major-versions`
and send me any errors from `flutter analyze`.

## 2. Server side

Install **Floware AI v90** first (see `MOBILE-APP-SERVER.md` in the v90 zip): run `09_Mobile_App.sql`, publish the
website, update the Windows service, then add logins on **Settings > Mobile App**.

## 3. Push notifications (order checked / confirmed)

The app works without this; it is needed only for notifications.

1. https://console.firebase.google.com > **Add project** (e.g. "Floware Order").
2. In a terminal:
   ```powershell
   dart pub global activate flutterfire_cli
   npm install -g firebase-tools      # needs Node.js
   firebase login
   flutterfire configure --project=<your-firebase-project-id> --platforms=android,ios
   ```
   This writes `lib/firebase_options.dart` (it replaces the placeholder) and `android/app/google-services.json`,
   and adds the Google services plugin to Gradle.
3. Firebase console > Project settings > **Service accounts** > **Generate new private key**. Paste that file into
   Floware **Settings > Mobile App > Push notifications**.
4. `flutter run` again, sign in, then use **More > Send test notification** on Settings > Mobile App.

## 4. Google Play Store

1. **App id**: `uk.co.flowares.floware_order` (set by `setup.ps1`). Change it before the first upload if you want
   another one (in `android/app/build.gradle.kts`: `applicationId`); it can never change afterwards.
2. **Signing key** (once, keep it safe; you need it for every update):
   ```powershell
   keytool -genkey -v -keystore C:\keys\floware-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Create `android/key.properties` (never share it):
   ```
   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=C:\\keys\\floware-upload.jks
   ```
   In `android/app/build.gradle.kts` add above `android {`:
   ```kotlin
   import java.util.Properties
   val keyProps = Properties().apply {
       val f = rootProject.file("key.properties"); if (f.exists()) load(f.inputStream())
   }
   ```
   and inside `android { ... }`:
   ```kotlin
   signingConfigs {
       create("release") {
           keyAlias = keyProps["keyAlias"] as String?
           keyPassword = keyProps["keyPassword"] as String?
           storeFile = (keyProps["storeFile"] as String?)?.let { file(it) }
           storePassword = keyProps["storePassword"] as String?
       }
   }
   ```
   and in `buildTypes { release { ... } }` change `signingConfig = signingConfigs.getByName("debug")` to
   `signingConfig = signingConfigs.getByName("release")`.
3. Build: `flutter build appbundle` > upload `build\app\outputs\bundle\release\app-release.aab` in the Play Console
   (start with **Internal testing**).
4. Play Console needs: a privacy policy URL (e.g. on flowares.co.uk), the data-safety form (account name, order
   history, voice recordings sent for transcription, crash data: none), screenshots, the 512x512 icon (`assets/icon.png`),
   and a test login for Google's review (make one on Settings > Mobile App).
5. Each update: raise `version:` in `pubspec.yaml` (e.g. `1.0.1+2`), `flutter build appbundle`, upload.

## 5. iOS (later, when Android looks perfect)

You need a Mac with Xcode and an Apple Developer account. On the Mac:

1. Copy the folder, run `flutter pub get`, then `cd ios && pod install`.
2. In `ios/Runner/Info.plist` add:
   ```xml
   <key>NSCameraUsageDescription</key><string>Scan your login QR code.</string>
   <key>NSMicrophoneUsageDescription</key><string>Send your order as a voice note.</string>
   ```
3. Xcode > Runner > **Signing & Capabilities**: your team, bundle id, add **Push Notifications** and
   **Background Modes > Remote notifications**. Upload your APNs key in Firebase > Project settings > Cloud Messaging.
4. `flutter build ipa`, upload with Transporter, then TestFlight > App Store.

## Code map

```
lib/
  main.dart                start-up
  config.dart              server address, app name
  theme.dart               colours from the logo (pink > purple) and card colours
  models.dart              products, basket lines, orders
  app_state.dart           sign-in, product list, favourites, basket, offline orders, sync
  services/api.dart        calls to /mobile/v1/...
  services/storage.dart    saves data on the phone (token in secure storage)
  services/matcher.dart    reads typed orders on the phone ("2 box tomatoes")
  services/push.dart       Firebase notifications (off until flutterfire configure)
  screens/                 login, QR scan, home, browse, cart, reorder, chat, orders
  widgets/                 product row, product icons, cards, quantity stepper
```

> I could not run Flutter here. If `flutter run` or `flutter analyze` shows errors, paste them to me and I'll fix them.
