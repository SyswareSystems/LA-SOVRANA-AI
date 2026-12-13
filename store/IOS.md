# La Sovrana Orders on iPhone (App Store)

The iOS project is ready in `C:\Projects\floware_order\ios`:

| Setting | Value |
|---|---|
| App name on the phone | La Sovrana Orders |
| Bundle ID | `uk.co.flowares.order` (same as Android) |
| Devices | iPhone only (no iPad, so no iPad screenshots needed) |
| Minimum iOS | 15.5 (iPhone 6s and newer) |
| Orientation | Portrait |
| Permissions text | Camera: "Scan the login QR code from La Sovrana." Microphone: "Send your order as a voice note." |
| Push | Background mode "remote notification" on |
| Export compliance | Only standard HTTPS, so set to exempt (`ITSAppUsesNonExemptEncryption = NO`) |

Apple only builds iPhone apps on a **Mac with Xcode**. Choose **A** (no Mac, recommended) or **B** (you have a Mac).

---

## 0. Apple Developer account (needed for both)

1. https://developer.apple.com/programs/enroll : enrol as an **Organisation** (Sysware Systems Limited, needs a D-U-N-S number, free from Dun & Bradstreet, takes a few days) or as an Individual. Costs **£79 a year** (US$99).
2. https://appstoreconnect.apple.com > **Apps > + > New App**
   - Platform iOS · Name **La Sovrana Orders** · Language English (UK)
   - Bundle ID: **uk.co.flowares.order** (register it first under Certificates, IDs & Profiles > Identifiers > App IDs, tick **Push Notifications**)
   - SKU: `lasovrana-orders`

---

## A. Build in the cloud with Codemagic (no Mac)

1. Put the project in a **private Git repository** (GitHub, Bitbucket or GitLab). Do not add `android\key.properties` or the `.jks` (already in `.gitignore`).
   ```
   cd C:\Projects\floware_order
   git init
   git add .
   git commit -m "La Sovrana Orders 1.0.0"
   git remote add origin https://github.com/<you>/lasovrana-orders.git
   git push -u origin main
   ```
2. https://codemagic.io > sign up with the same Git account > **Add application** > choose the repository > **Flutter App** > it finds `codemagic.yaml`. (Free tier: 500 build minutes a month on Mac.)
3. App Store Connect > **Users and Access > Integrations > App Store Connect API** > **+** > name `Codemagic`, access **App Manager** > download the `.p8` key, note the **Issuer ID** and **Key ID**.
4. Codemagic > **Team settings > Integrations > Developer Portal > Connect** > name it exactly **Sysware App Store Connect** > paste Issuer ID, Key ID, upload the `.p8`.
5. Codemagic > the app > **Code signing identities > iOS certificates > Generate certificate** (type *Apple Distribution*), then **iOS provisioning profiles > Fetch profiles** for `uk.co.flowares.order` (App Store).
6. **Start new build** > workflow **ios-testflight**. In about 20 minutes the app appears in App Store Connect > **TestFlight**.
7. TestFlight: add yourself (and staff) as testers, install **TestFlight** on the iPhone, open the invite, test.

---

## B. Build on a Mac

1. Install **Xcode** (App Store), **Flutter** (https://docs.flutter.dev/get-started/install/macos) and CocoaPods (`sudo gem install cocoapods`).
2. Copy the `floware_order` folder to the Mac, then:
   ```
   cd floware_order
   flutter pub get
   open ios/Runner.xcworkspace
   ```
3. Xcode > **Runner** target > **Signing & Capabilities**: Team = your Apple account, Bundle Identifier `uk.co.flowares.order`, **+ Capability**: **Push Notifications** (Background Modes > Remote notifications is already set).
4. Test on an iPhone: plug it in, `flutter run --release`.
5. Build and upload: `flutter build ipa`, then open **Transporter** (Mac App Store), drag in `build/ios/ipa/*.ipa`, **Deliver**. It appears in TestFlight.

---

## Push notifications on iPhone (when Firebase is set up)

1. Firebase console > project > **Add app > iOS**, bundle ID `uk.co.flowares.order` (or run `flutterfire configure --platforms=android,ios`, which also writes `ios/Runner/GoogleService-Info.plist`).
2. Apple Developer > **Keys > +** > tick **Apple Push Notifications service (APNs)** > download the `.p8`.
3. Firebase > Project settings > **Cloud Messaging > Apple app configuration** > upload the APNs `.p8` with its Key ID and your Team ID.
4. Rebuild. The same Floware server key sends to both Android and iPhone.

---

## App Store listing (App Store Connect > the app > version 1.0)

| Field | Value |
|---|---|
| Name | La Sovrana Orders |
| Subtitle (30) | Trade ordering, in seconds |
| Promotional text | Order from La Sovrana with your own prices: browse, reorder, chat or voice. |
| Description | Same as Google Play (store/PLAY-STORE.md, full description) |
| Keywords (100) | ordering,wholesale,restaurant,chef,produce,fruit,vegetables,food,trade,reorder |
| Support URL | https://flowares.com (or https://app.flowares.com) |
| Privacy Policy URL | https://app.flowares.com/Privacy.aspx |
| Category | Business (secondary: Food & Drink) |
| Age rating | 4+ (answer "None" to everything) |
| Price | Free |
| Screenshots | iPhone 6.9" (1320 x 2868) or 6.7" (1290 x 2796): 3 to 5 (Home, Browse, Quick chat, Basket, My orders). Take them from TestFlight on a big iPhone, or the iOS simulator on a Mac |

**App Privacy** (App Store Connect > App Privacy): Contact info (name, e-mail, phone), Purchases (order history), User content (audio: voice notes; other: typed orders), Identifiers (user ID), Usage data: none. All **linked to the user**, **not used for tracking**, purpose **App Functionality**.

**App Review Information** (important, Apple checks business apps closely):
- Sign-in required: **Yes**: user name `playreview`, password (from Settings > Mobile App).
- Notes:
  ```
  La Sovrana Orders is a business-to-business ordering app for trade customers of La Sovrana,
  a UK food wholesaler. Accounts are created by La Sovrana for its existing customers; there is
  no public sign-up and no in-app payment (customers are invoiced by La Sovrana).
  Demo account above points to a test customer. To delete an account: menu (top right) > Delete my account.
  ```
- Contact: your name, phone, info@syswares.co.uk

**Submit for review** after a TestFlight test. First review usually takes 1 to 3 days.

> Apple guideline to keep in mind: an app for one company's existing customers is accepted as a business app
> when the review notes explain it (above). If Apple ever asks, the alternative is "Unlisted app distribution".
