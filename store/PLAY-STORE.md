# La Sovrana Orders on Google Play: everything to upload

App id: **uk.co.flowares.order** · Version **1.0.0 (1)** · Developer: **Sysware Systems Limited**

Files in this folder:
- `play-icon-512.png`: App icon (512 x 512)
- `play-feature-1024x500.png`: Feature graphic (1024 x 500)

---

## 1. Build the file for Google Play (on your PC)

```
cd C:\Projects\floware_order
$env:Path += ";C:\Users\jzics\flutter\bin"
powershell -ExecutionPolicy Bypass -File .\make-release-key.ps1     # ONCE: makes C:\keys\floware-upload.jks
flutter build appbundle
```
Upload: `build\app\outputs\bundle\release\app-release.aab`

**Back up `C:\keys\floware-upload.jks` and its password** (USB stick + password manager). You need them for every update.

Before each later update: raise `version:` in `pubspec.yaml` (1.0.0+1 > 1.0.1+2 > ...), then `flutter build appbundle`.

> The app id changed from the test build (`uk.co.flowares.floware_order`) to `uk.co.flowares.order`.
> Uninstall the old test app from your phone, then install the new one.

---

## 2. Create the app (Play Console > Create app)

| Field | Value |
|---|---|
| App name | La Sovrana Orders |
| Default language | English (United Kingdom), en-GB |
| App or game | App |
| Free or paid | Free |
| Declarations | Tick Developer Program Policies and US export laws |

---

## 3. Store listing (Grow > Store presence > Main store listing)

**App name** (30 max)
```
La Sovrana Orders
```

**Short description** (80 max)
```
Order from La Sovrana in seconds: browse, reorder, chat or send a voice note.
```

**Full description** (4000 max)
```
La Sovrana Orders is the ordering app for La Sovrana's trade customers: restaurants, cafés, pizzerias and chefs.

Sign in with the login (or QR code) La Sovrana gives you and order in seconds, with your own prices.

WAYS TO ORDER
• Browse & order: every product by category, with your price, box or split (kg, each...), pack size and a note for each line.
• Reorder: send any order from the last two weeks again, or change it first.
• Quick chat: type a product and tap Box or Kg, or write your whole order like a message ("2 box tomatoes, 5kg onions") and the app finds the products.
• Voice notes: say your order and the app turns it into lines for you to check.
• Favourites: star the products you buy every week.
• Bought before: the products you order most, ready to add.

ALWAYS IN CONTROL
• Choose your delivery day; the app follows La Sovrana's cut-off time and delivery days.
• Check everything in the basket before you send.
• No signal? Your order is saved on the phone and sent automatically when you are back online, never twice.
• Follow each order: received, checked, confirmed, with La Sovrana's reference.

FOR TRADE CUSTOMERS
La Sovrana Orders is for La Sovrana's business customers. You need a login from La Sovrana; there is no public sign-up.

Powered by Floware, made by Sysware Systems Limited, UK.
Help: info@syswares.co.uk
```

**Graphics**
- App icon: `play-icon-512.png`
- Feature graphic: `play-feature-1024x500.png`
- Phone screenshots (2 to 8, take them on your phone): 1 Home cards · 2 Browse & order (Box/Kg + prices) · 3 Quick chat · 4 Basket with delivery day · 5 My orders (Confirmed)
  Use a test customer so no real prices or names are shown.

**Category:** Business (or Food & Drink) · **Tags:** Ordering, Business
**Contact:** info@syswares.co.uk · Website: https://flowares.com
**Privacy policy:** https://app.flowares.com/Privacy.aspx

---

## 4. App content (Policy > App content)

| Section | Answer |
|---|---|
| Privacy policy | https://app.flowares.com/Privacy.aspx |
| Ads | No, the app has no ads |
| App access | **All or some functionality is restricted** > add instructions (see below) |
| Content rating | Questionnaire: category *Utility/Productivity/Communication/Other*; answer **No** to violence, sexual content, drugs, gambling, user-generated public content. Result: Everyone / PEGI 3 |
| Target audience | **18 and over** (business app). Not designed for children |
| News app | No |
| COVID-19 apps | No |
| Data safety | See section 5 |
| Government app | No |
| Financial features | None |
| Health | None |

**App access: instructions for Google's reviewers**
Make a login on Floware > Settings > Mobile App for a TEST customer (e.g. user `playreview`), then fill in:
```
User name: playreview
Password: (the password you set)
Steps: open the app and sign in. Browse & order > add products > Basket > Send order.
This is a business ordering app: logins are created by the supplier, there is no public sign-up.
```

---

## 5. Data safety form

**Does your app collect or share any of the required user data types?** Yes
**Is all user data encrypted in transit?** Yes (HTTPS only)
**Do you provide a way for users to request that their data is deleted?** Yes. In the app: menu > Delete my account, or e-mail info@syswares.co.uk.
Delete-account web link (if asked): https://app.flowares.com/Privacy.aspx (section on deletion)

| Data type | Collected | Shared | Optional? | Purpose |
|---|---|---|---|---|
| Personal info > Name | Yes | No | Required | Account management, App functionality |
| Personal info > Email address | Yes (if the supplier enters it) | No | Optional | Account management |
| Personal info > Phone number | Yes (if the supplier enters it) | No | Optional | Account management |
| Personal info > User IDs | Yes (login name) | No | Required | Account management |
| Financial info > Purchase history | Yes (orders placed) | No | Required | App functionality |
| Audio > Voice or sound recordings | Yes (only when the user sends a voice note) | **Yes**, sent to the AI provider (OpenAI) to turn speech into text, not kept | Optional | App functionality |
| Messages > Other in-app messages | Yes (typed orders read by "Smart read") | **Yes**, AI provider (OpenAI) to find products | Optional | App functionality |
| App activity > Other actions | Yes (favourites) | No | Optional | App functionality |
| Device or other IDs | Yes (push-notification token) | No | Optional | App functionality (order notifications) |

Not collected: location, contacts, photos/videos (the camera only scans the login QR code, nothing is stored), files, calendar, health, financial account details, web history.
"Ephemeral processing": voice recordings are processed and **not stored**; answer accordingly if the form asks.

---

## 6. Release

1. **Testing > Internal testing** > Create release > upload `app-release.aab` > Release name `1.0.0` > notes below > Save > Review > Start rollout. Add yourself and staff as testers (e-mail list) and install from the opt-in link.
2. **Personal developer account (created after Nov 2023)?** Google requires **Closed testing with at least 12 testers for 14 days in a row** before Production. Use customers' chefs as testers. Organisation account (Sysware Systems Limited): not required.
3. **Production** > Create release > same .aab > Countries: United Kingdom (and any others) > Review > Start rollout. First review usually takes 1 to 7 days.

**Release notes (en-GB)**
```
First release of La Sovrana Orders:
• Browse and order with your own prices, box or split
• Reorder any order from the last 2 weeks
• Quick chat: type, tap Box/Kg, or send a voice note
• Choose your delivery day, follow each order's status
• Works without signal; orders are sent when you are back online
```

---

## 7. Before you press "Production"

- [ ] One full test: order on the phone > appears in the Floware Orders screen > Export to Sysware > phone shows Confirmed
- [ ] Settings > Mobile App: phone and e-mail for customers filled in (shows the "Need help?" card)
- [ ] New QR codes made for every login (old ones contain flowares.co.uk)
- [ ] Review login `playreview` works and points at a test customer
- [ ] Privacy policy has the "Ordering app: microphone and camera" paragraph
- [ ] Push notifications (optional but recommended): Firebase set up, see the app README step 3
- [ ] Upload key backed up
