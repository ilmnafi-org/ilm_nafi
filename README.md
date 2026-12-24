# Ilm Nafi

A Flutter app for Islamic learning and daily practice: Qur'an reading with
translations and tafsir, hadith, adhkar, du'a, prayer times, a Qur'an khatm
tracker, verified scholarship listings and a notification inbox.

The app is a thin client over the Ilm Nafi API. **All content comes from the
API — there is no demo or hardcoded content in the app.** An account is
required: signing in is enforced at the app root, and there is no guest mode.

## API

| Setting | Value |
|---|---|
| Production base URL | `https://api.ilm-naafi.com` |
| Override | `flutter run --dart-define=API_BASE_URL=http://localhost:8787` |

Every response uses the envelope `{success, data}` / `{success, error:{code,
message}}`, which `lib/core/api_client.dart` unwraps into either data or an
`ApiException` with a user-facing message.

### Session handling

- Tokens are stored with `flutter_secure_storage` (Keychain / Keystore).
- Access tokens live for 15 minutes; a `401` triggers a **single-flight**
  refresh via `POST /auth/refresh` and the original request is replayed once.
- A rejected refresh clears the local session and returns the user to sign-in,
  popping any pushed routes so the sign-in screen is visible.
- Signing out revokes the session server-side and clears the local tokens.

## Screens

- **Auth** — register (name/email/password, terms), sign in, forgot password,
  email-verification resend, inline error mapping from API codes.
- **Home** — next prayer from saved settings, adhkar/khatm progress, continue
  reading, scholarship preview, du'a of the day, unread notification badge.
- **Qur'an** — 114 surahs from the API, search, continue-reading, reader with
  Arabic (Hafs), QuranEnc translation/tafsir picker (en/ar/fr/yo/ha),
  per-ayah bookmarks, reading progress, source attribution shown with the text.
- **Practice** — adhkar today, khatm, prayer times, Ramadan suhoor/iftar.
- **Learn** — hadith, adhkar, du'a, prayer, khatm, scholarships.
- **Hadith** — collections → books → paginated narrations → detail, full-text
  search, Sunnah.com source credit.
- **Adhkar** — categories, dhikr with repeat counters, completion tracking.
- **Du'a** — 9 categories / 67 sourced supplications, Arabic + transliteration
  + translation.
- **Opportunities** — live scholarships with level filters, deadline and
  official provider link.
- **Notifications** — inbox, mark read / read all, deep links to prayer/adhkar.
- **Profile / Settings** — display name (moderated), email verification,
  sessions list, password reset email, timezone, explicit-content filter,
  prayer location and calculation method, sign out, delete account.

## Content attribution

Published content is displayed verbatim and always credited:

- Qur'an translations/tafsir: `Source: QuranEnc.com — <publication>, version <v>`
  (Al-Mukhtasar is credited to the Tafsir Center for Quranic Studies, and
  At-Tafsir Al-Muyassar to King Fahd Complex — the API supplies the exact line).
- Hadith: `Sunnah.com` reference per narration.
- Du'a/adhkar: sourced from Hisnul Muslim via the API.

Ilm Nafi never translates, summarises or paraphrases published Islamic text.

## Requirements

- Flutter 3.47+ / Dart 3.13+
- Android 6.0+ (minSdk 23) or iOS 13+
- Location permission is optional; prayer times also work from manual
  coordinates or a city preset plus an IANA timezone.

## Running

```bash
flutter pub get
flutter run
```

## Verification

```bash
flutter analyze     # clean
flutter test        # auth gate, registration, validation
flutter build web   # compiles cleanly
dart run tool/verify_models.dart   # parses every live content endpoint
```

## Not yet wired (backend gaps, tracked in the API handoff)

- **Native push (FCM/APNs):** the backend has a device registry and FCM sender,
  but the app needs a Firebase project (`google-services.json`,
  `GoogleService-Info.plist`) and bundled notification sounds before tokens can
  be registered. Until then prayer/adhkar alerts arrive as in-app notifications
  in the inbox.
- **AI companion:** no moderated AI endpoint exists yet.
- **Audio playback:** `quran_reciters`/`quran_audio` are empty server-side;
  recitation audio should come from the Quran Foundation provider.
- **Passkeys:** configured for the web origin only; native association is
  outstanding.
