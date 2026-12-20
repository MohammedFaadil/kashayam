# Kashayam (prototype): handover

Numbers in the file names (such as 1.0.2) are only a naming convention for this folder. The app shows no version number.

## Files
| File | Use |
|---|---|
| `Kashayam-1.0.3.apk` | **Current build** (adds the test account picture). Same details as 1.0.2 below. |
| `Kashayam-1.0.2.apk` | Previous build. Install on Android phones for testing. Includes the Admin panel and team test login. Android 7.0 (API 24) or newer, targets API 36. |
| `Kashayam-1.0.0-test.apk` (old) | Install on Android phones for testing. Includes the Admin panel. Android 7.0 (API 24) or newer, targets API 36. |
| `Kashayam-1.0.0-playstore.aab` | Draft Play Store bundle, Admin panel switched off. See "Known build issue". |
| `play-store-icon-512.png` | Store listing icon (temporary logo). |

> `Kashayam-1.0.3.apk` is current. The `.aab` and the 1.0.0 APK are **older builds**.

## Test account picture
`app/assets/test/test_user.jpg` is the profile picture of the test login. It is packed into every build, including
`SHOW_ADMIN=false` ones. Before a public release, delete the file, its `assets/test/` line in `pubspec.yaml` and
`kTestPhoto`'s uses, unless you have permission from the person pictured and the owner of the photo.

## Camera scanning (added 2026-12-01)
- The app now declares `CAMERA` (camera hardware is marked not required). Include camera use in the Play Data safety form and
  the published privacy policy. Scanning adds Google ML Kit, so the APK is about 90 MB (it was about 74 MB).
- A box QR holds `KASHAYAM:<8-character code>`. Codes are checked **only against orders stored on the same phone**; there is no server.
- To test: place an order, move it to Delivered with the staff button, open tracking, tap "Staff: show box QR label",
  show that picture on another screen and scan it from "Activate your box" on the phone that placed the order.
- The "Family members" screen was removed because nothing in the app used it.

## Team test login (test APK only)
Phone `9000012345`, OTP `482916`: opens a monthly plan that is part-way through, with calendar history. It is not included
when building with `--dart-define=SHOW_ADMIN=false`. Other numbers accept any 6 digits (no SMS is sent). Accounts are only
separated on one phone and are NOT secure until real OTP login and a server exist.

The app declares `SCHEDULE_EXACT_ALARM` for the optional "On-time delivery" reminder setting; Play Console may ask you to justify it.

## Back up the signing key now
Copy `app/android/upload-keystore.jks` and `app/android/key.properties` to a private, safe place.
Do not share them or put them in a public repository. Future updates are signed with this key.

## Known build issue
`flutter build appbundle` ends with "failed to strip debug symbols" because Android SDK Command-line Tools are not installed.
The bundle is written, its signature verifies, its 64-bit libraries are 16 KB aligned and it contains debug symbol files,
but Flutter reports the build as failed. Before uploading:
1. Android Studio > SDK Manager > SDK Tools > install "Android SDK Command-line Tools".
2. Run `flutter doctor --android-licenses`, read and accept.
3. Rebuild: `flutter build appbundle --release --dart-define=SHOW_ADMIN=false`

## Rebuild commands (run in `app/`)
- Tests: `flutter test`
- Screen pictures: `flutter test test/screens_test.dart --update-goldens --dart-define=SHOTS=true`
- Test APK: `flutter build apk --release`

Herb data (run in `tools/`): `python build_herbs.py`, then `python apply_covers.py`, `python finalize_herbs.py`, then `python apply_content.py`.
This overwrites `app/assets/data/herbs.json`.

## Before a public Play Store release
Use Play internal or closed testing until all of these are done.

**Content and compliance**
- **Important:** the app no longer shows any "sample" or "not reviewed" labels (removed on request). The content has NOT become verified.
  Do not publish until the reviews below are done.
- Expert approval of every Kashayam: herbs, grams, before/after food, the 30-minute gap, recommended meal time, health-concern matching and
  cautions. All were assigned by the AI assistant.
- **Legal review of health-concern recommendations** (BP/cholesterol, blood sugar, heart, kidney, liver, eye). India restricts advertising
  remedies for several diseases (including the Drugs and Magic Remedies (Objectionable Advertisements) Act) and FSSAI restricts food health
  claims. A lawyer must confirm this feature is permitted, or it must be removed.
- Payments: the app says no payment is collected. Do not take public orders until real payment and order handling exist.
- Expert review of herb pages (`tools/herb_info_a.py`, `herb_info_b.py`, safety notes in `catalog.py`). Traditional use, research summaries, nutrition,
  processing and cup amounts were written from the AI assistant's general knowledge, not checked against sources. A qualified expert must verify every
  statement, especially the 46 cup recipes, before release.
- A botanist to check that every photo shows the right species. 7 herbs have no photo: Jatamansi, Marsh Barbel (Neer Mulli),
  Tropical Amaranth, Spleen Amaranth, Vidanga, Kutki, Chirata.
- A native speaker to check Hindi, Tamil, Telugu and Kannada names and labels.
- FSSAI licence and product classification, labelling and permitted claims.
- Final terms, privacy policy (published web page), support contact, account deletion process.
- Wikipedia text and photo credits are shown in the app; keep them.

**Engineering**
- Real login (OTP and Google), backend and MongoDB. `Storage` in `lib/data/store.dart` is the local storage layer;
  shared data (blends, stock, orders) will also need a server API, not only a different storage class.
- Staff-only admin on the server.
- Payment gateway with server-side verification, courier tracking, server-issued activation codes (camera scanning is built).
- Server-side price, stock and order handling.
- Remove demo buttons and sample wording once the real services work.

**Play Console**
- Confirm the app ID `com.kashayam.app` before the first upload. It cannot be changed afterwards.
- Developer account, store listing, screenshots, Data safety form, health apps declaration, content rating.
- Some new personal accounts must run a closed test with 12 testers for 14 days first.
- Recheck the current target API requirement (API 36 for submissions from 31 August 2026):
  https://support.google.com/googleplay/android-developer/answer/11926878
