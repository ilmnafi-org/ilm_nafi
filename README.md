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
- The last known profile and settings are cached in secure storage, so relaunching
  the app opens straight into the signed-in shell (even offline) while `/auth/me`
  and `/user/settings` refresh in the background. Only a rejected refresh token,
  an explicit sign-out, or account deletion clears that cache.

## Screens

- **Auth** — register (name/email/password, terms), sign in, forgot password,
  email-verification resend, inline error mapping from API codes.
- **Home** — next prayer from saved settings with the Hijri date, a now-playing
  card while Qur'an recitation is active, worship/streak summary, daily
  reading-plan progress, post-salah adhkar prompt, adhkar/khatm progress,
  continue reading, continue learning, scholarship preview and saved
  scholarships, du'a of the day, hadith of the day, quick links (Qur'an index,
  playlists, library, reading plan, reminders, search, Ramadan, setup guide)
  and an unread notification badge.
- **Qur'an** — 114 surahs from the API, search, continue-reading, juz'/hizb/page
  index, saved playlists, reader with Arabic (Hafs), QuranEnc
  translation/tafsir picker (en/ar/fr/yo/ha), per-ayah bookmarks, notes,
  copy/share with source credit, per-ayah tafsir, reading progress and offline
  cache. The reader supports Arabic/translation text sizing and three paper
  tones. Playback uses an app-wide controller with a persistent mini player on
  every tab, a full player with seek, previous/next surah, repeat, speed and a
  sleep timer, background/lock-screen controls, and automatic next-surah
  playback.
- **Practice** — adhkar today, khatm, prayer times, Ramadan suhoor/iftar.
- **Learn** — hadith, adhkar, du'a, prayer, khatm, scholarships.
- **Hadith** — collections → two-column book grid → server-paginated narration
  cards → detail, full-text search with collection, book and grade filters,
  Sunnah.com source credit, saved narrations, recently read, notes and sharing.
  Narration lists page 10 at a time with prev/next, a "page x of y" indicator
  and a jump-to-page picker.
- **Adhkar** — themed groups from `/adhkar/groups` (Prayer, Sleep & Waking,
  Travel, …) → the categories inside each group → dhikr with repeat counters
  and completion tracking; favourites, in-category search, audio clips and
  sharing.
- **Du'a** — categories, Arabic + transliteration + translation; favourites,
  custom collections, audio clips, search and sharing.
- **Opportunities** — live scholarships with level filters, deadline, save to
  library with deadline reminders, share and official provider link.
- **Notifications** — inbox, mark read / read all, deep links to prayer/adhkar.
- **My library** — saved hadith, du'a, adhkar, scholarships and personal notes.
- **Reminders** — local notifications for prayer, morning/evening adhkar, the
  daily hadith, Sunnah fasting and scholarships, each with an adjustable time.
- **Reading plan** — daily verse target, streak, 14-day activity strip and
  automatic logging as verses are read.
- **Prayer tools** — monthly timetable, full-screen mosque-style countdown,
  full-screen Qibla compass with calibration guidance, prayer log (on time /
  late / missed), saved locations, Ramadan calendar with a fasting log, and
  Hijri dates.
- **Profile / Settings** — display name (moderated), email verification,
  sessions list, password reset email, timezone, explicit-content filter,
  prayer location/calculation/alerts (opened as a bottom panel), reading
  appearance, Qur'an translation language, default reciter, prayer tools,
  library, Qur'an index, playlists, reading plan, reminders, app lock (PIN or
  biometrics), offline cache, JSON data export, setup guide, data sources &
  credits, sign out and delete account.
- **Prayer times** — countdown to the next prayer, Qibla bearing compass,
  Ramadan suhoor/iftar, full daily schedule with sunrise, calculation setup
  summary and a post-salah adhkar link.
## Content attribution

Published content is displayed verbatim and always credited:

- Qur'an translations/tafsir: `Source: QuranEnc.com — <publication>, version <v>`
  (Al-Mukhtasar is credited to the Tafsir Center for Quranic Studies, and
  At-Tafsir Al-Muyassar to King Fahd Complex — the API supplies the exact line).
- Hadith: `Sunnah.com` reference per narration.
- Du'a/adhkar: sourced from Hisnul Muslim via the API.

Ilm Nafi never translates, summarises or paraphrases published Islamic text.

## Recitation audio

The main reciter catalogue comes from `GET /quran/audio/chapter-reciters`,
which returns every full-surah reciter on the backend (Quran Foundation and
MP3Quran.net — 200+ entries). Each entry carries the reciter id used by
`GET /quran/audio/chapter/{surah}?reciter={id}`; the playback URL is prefetched
and cached for the session. The picker shows the full catalogue with search by
name, style and qira'ah. Full-surah playback uses previous/next as ±10 second
skips; ayah-by-ayah fallback moves between verses and auto-advances. The
expanded player adds a seek slider and current/total time, next/previous surah, repeat modes, playback speed and a sleep timer.

Playback uses an app-wide audio controller, so recitation keeps playing when
you leave the reader for other tabs; the Home overview shows a now-playing card
with surah/reciter details, Arabic name, elapsed/total time, play/pause,
previous/next and progress while a surah is active. When a full-surah file
finishes, playback automatically continues with the next surah (wrapping from
114 back to 1) using the same reciter, and the reader follows along if it is
open.

If that catalogue is empty or unreachable, the app falls back to
`GET /quran/reciters` with ayah-by-ayah audio from
`GET /quran/audio/surah/{surah}?reciter={id}`, then to a curated everyayah.com
list (Alafasy, Abdul Basit, As-Sudais, Al-Minshawi, Al-Husary, Maher Al
Muaiqly, Yasir Al-Dosari) using
`https://everyayah.com/data/<directory>/<SSS><AAA>.mp3`.

## On-device data

The API holds the account, reading progress, khatm plan and adhkar counters.
Everything personal and offline lives in `lib/core/local_data.dart`
(`SharedPreferences`, one JSON document): Qur'an bookmarks cache, hadith
bookmarks and recent reads, saved du'a, adhkar favourites, du'a collections,
saved scholarships, notes, reading plan and streak, prayer/fasting logs, saved
locations, Qur'an playlists, reminder preferences, reading appearance, default
translation/reciter, app-lock preference and cached surah/prayer-time copies for
offline use. Users can export this document from Settings. Bookmark and note
data is independent of the API so it survives offline and account switches.

## Audio and notifications

`just_audio_background` powers lock-screen, notification and headset controls
for the single app-wide Qur'an player. The Android manifest declares the media
playback foreground service and receiver; iOS enables the `audio` background
mode. Local reminders use `flutter_local_notifications` with the device
timezone (`flutter_timezone`) and the Android boot receiver so schedules
survive a reboot. Prayer alerts are refreshed from the API's calculated times
whenever prayer times load.
## Typography and licences

- `assets/fonts/Amiri-Regular.ttf` and `assets/fonts/AmiriQuran-Regular.ttf` are
  used for Arabic text. Both are licensed under the SIL Open Font License 1.1;
  the licence files live next to the fonts in `assets/fonts/`.
- The adhkar topic illustrations are drawn in code
  (`lib/widgets/topic_art.dart`), so they stay sharp on every screen density
  and add no image payload.

## Requirements

- Flutter 3.47+ / Dart 3.13+, JDK 17 and Android SDK Platform 37 (AGP 9.1 /
  Gradle 9.3.1 for the notification and audio plugins), or iOS 13+
- Android 6.0+ (minSdk 23)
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
flutter test        # auth gate, session persistence, responsive pages, models
flutter build apk --debug
```

Widget tests use a fake HTTP layer (`test/support/fake_api.dart`) with realistic
fixtures, so no network access is needed. `test/session_restore_test.dart`
covers restoring a stored session and cached profile, including offline launch;
`test/responsive_shell_test.dart` walks every tab and key page at 320dp.

## Feature coverage notes

- **App theme:** the reader has three real paper tones plus Arabic/translation
  sizing. A global dark mode would require moving every screen off the static
  light `AppColors` palette to a theme-aware palette; that is not in this batch.
- **Home-screen widget:** the mosque-style countdown is a full-screen in-app
  view. A native Android/iOS home-screen widget needs platform widget/extension
  code and is not included.
- **Nasheed audio library:** the API has no nasheed/media/playlist endpoint, so
  no nasheed catalogue is shown. Qur'an playlists are implemented on-device.
- **Tajweed / word-by-word:** the API does not expose word segments or tajweed
  rules, so these views cannot be rendered from real data yet.
- **Qur'an verse full-text search:** `/quran/search` returns ayah ids without
  surah/ayah numbers or text, so global search currently matches surah names;
  hadith, du'a, adhkar, scholarships and notes are searched in full.
## Not yet wired (backend gaps, tracked in the API handoff)

- **Native push (FCM/APNs):** the backend has a device registry and FCM sender,
  but the app needs a Firebase project (`google-services.json`,
  `GoogleService-Info.plist`) and bundled notification sounds before tokens can
  be registered. Until then prayer/adhkar alerts arrive as in-app notifications
  in the inbox.
- **AI companion:** no moderated AI endpoint exists yet.
- **Passkeys:** configured for the web origin only; native association is
  outstanding.



