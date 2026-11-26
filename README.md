# Onyame Nkae

**Bahá'í prayers in Akuapem Twi and Dangme — offline, with audio.**

Onyame Nkae ("Remembrance of God") is a Flutter app that brings Bahá'í prayers
to Twi and Dangme speakers in Ghana. The prayer library ships with the app, so
reading, search, favorites, and audio playback all work without an internet
connection.

## Screenshots

| Home — Twi | Home — Dangme |
| :---: | :---: |
| ![Home screen with Twi sections](docs/screenshots/home.twi.png) | ![Home screen with Dangme sections](docs/screenshots/home.dangme.png) |

| Prayer — Twi | Prayer — Dangme |
| :---: | :---: |
| ![Prayer detail screen in Twi](docs/screenshots/prayer.twi.png) | ![Prayer detail screen in Dangme](docs/screenshots/prayer.dangme.png) |

| Search | Favorites |
| :---: | :---: |
| ![Search across prayers](docs/screenshots/search.png) | ![Favorites tab](docs/screenshots/favourite.png) |

| Settings — Light | Settings — Dark |
| :---: | :---: |
| ![Settings in light theme](docs/screenshots/settings.png) | ![Settings in dark theme](docs/screenshots/dark.png) |

## Features

- **Two languages** — Akuapem Twi and Dangme, switchable with a filter on the home screen
- **Offline-first** — no network required for any core feature
- **Organized library** — section headings and sub-groups for Nnapɔn Nna Mpae, Ahintasɛm, Be Ngua Yemi Kuaefami, and Kɔkɔmi Munyuhi
- **Search** — by title, prayer name, or words in the prayer text
- **Favorites** — saved locally and shown in their own tab
- **Audio playback** — play/pause per prayer; playback stops when the app goes to the background
- **Reading comfort** — light/dark/system theme, font family, font size 16–36, keep-screen-on
- **Share** — send a prayer's title and text to other apps
- **Typography** — drop caps and inline markdown in prayer text
- **Tablet-ready** — side-by-side list and detail layout on wide screens

## Content

| Language | Seed file | Entries | With audio |
| --- | --- | ---: | ---: |
| Twi | `assets/data/akuapem_twi_prayers.json` | 49 | 46 |
| Twi | `assets/data/akuapem_twi_hidden_words.json` | 23 | 23 |
| Dangme | `assets/data/krobo_prayers.json` | 35 | 21 |
| Dangme | `assets/data/krobo_hidden_words_arabic.json` | 72 | 0 |
| Dangme | `assets/data/krobo_persian_hidden_words.json` | 84 | 0 |
| **Total** | | **263** | **90** |

Audio files live under `assets/audio/`:

- `assets/audio/twi/twi_prayers/`
- `assets/audio/twi/twi_hidden_words_arabic/`
- `assets/audio/dangme/dangme_prayers/`

## Tech stack

| Area | Choice |
| --- | --- |
| UI | Flutter 3.50 stable, Material 3 (`material_ui`) |
| State | `provider` with `ChangeNotifier` |
| Storage | SQLite via `sqflite` (`sqflite_common_ffi` on desktop) |
| Preferences | `shared_preferences` |
| Audio | `audioplayers` |
| Sharing | `share_plus` |
| Keep awake | `wakelock_plus` |
| Typography | Noto Sans, `flutter_drop_cap_text` |

Android and iOS are the target platforms. Desktop builds run through
`sqflite_common_ffi` for development but are not officially supported.

## Getting started

**Prerequisites**

- Flutter 3.50.1 stable or newer (Dart 3.12.2+)
- Android SDK and/or Xcode

```bash
flutter pub get
flutter run
```

Static analysis and tests:

```bash
flutter analyze
flutter test
```

## Project structure

```
lib/
  main.dart                    App bootstrap, theme, database-ready gate
  data/seed_data.dart          Seed hash, matching rules, database sync
  models/prayer.dart           Prayer model (SQLite row <-> object)
  providers/                   Theme, font, and favorites state
  screens/                     Home, category, search, detail, settings
  services/                    Database, seed loader, favorites, preferences, timing
  utils/                       Categories, navigation, markdown, colors
  widgets/                     Shared widgets
assets/
  data/                        Seed prayer JSON (bundled)
  audio/                       MP3 recordings (Twi and Dangme)
  fonts/                       Noto Sans (regular, medium, semibold, bold)
  icon/                        Launcher icon source
  timings/                     Word-level timing JSON (experimental)
test/                          Seed sync and widget tests
docs/
  screenshots/                 README screenshots
tools/                         Development-only maintenance scripts
```

## Prayer data format

Each seed file is a JSON array of prayer objects:

```json
{
  "title": "AKƆNKYE 1",
  "category": "Akɔnkye",
  "content": "Ayeyi nka Wo, O Nyankopɔn...",
  "introduction": "Optional introduction shown before the prayer",
  "instruction": "Optional instruction shown with the prayer",
  "prayer_name": "Optional short display name",
  "author": "Bahá'u'lláh",
  "audiopath": "assets/audio/twi/twi_prayers/Akonkye1_Ayeyi_nka_Wo.mp3",
  "language": "Twi",
  "number": "1",
  "dropcap": true
}
```

| Field | Required | Notes |
| --- | --- | --- |
| `title` | yes | Prayer title, also used for list ordering |
| `category` | yes | Must match a category in `lib/utils/categories.dart` to appear under a section |
| `content` | yes | Full prayer text; supports inline markdown |
| `introduction` | no | Italic introduction shown above the prayer |
| `instruction` | no | Instruction text shown with the prayer |
| `prayer_name` | no | Short name, also searchable |
| `author` | no | Usually `Bahá'u'lláh`, `The Báb`, or `ʻAbdu'l-Bahá` |
| `audiopath` | no | `null` or an asset path starting with `assets/` |
| `language` | yes | `Twi` or `Dangme` — only these are seed-managed |
| `number` | no | Display/index number |
| `dropcap` | no | Defaults to `true`; set `false` for short prayers |

Seed files must be valid UTF-8 JSON. The Twi and Dangme orthographies use
`ɔ`, `ɛ`, and `ŋ`; editing tools that mishandle UTF-8 will corrupt them silently.

### How seed sync works

At startup `DatabaseService` computes an FNV-1a hash over all five seed files
and compares it with the hash stored in `SharedPreferences`. When the hash
changes — or the `prayers` table is empty — `seedDatabase()` runs:

1. **`audiopath`** — unique per prayer; the row is updated in place, preserving
   its id and any favorites link.
2. **`title + language + content`** — exact match; already in sync.
3. **`title + language`** — same prayer with changed content; updated in place.
4. **`content + language`** — only when `audiopath` is null; the prayer was
   renamed, so the old row is deleted and re-inserted.
5. Any Twi/Dangme row that no longer appears in the seed data is deleted.

**Editing a seed file and rebuilding is enough — no `_dbVersion` bump needed.**
The version in `database_service.dart` only changes for schema changes. Because
assets are bundled into the build, a JSON edit requires a rebuild (`flutter run`
or a new build); hot reload alone does not replace assets.

If a seed file is malformed, the sync is skipped, the error is logged with
`debugPrint`, the previous hash is kept, and the app continues with the data
already in the database. The sync retries on the next launch.

## Categories and sub-groups

Category names are defined in one place: `lib/utils/categories.dart`. The home
screen builds its sections from:

- `nnaponSubGroups` — sub-groups under **Nnapɔn Nna Mpae**
- `beNguaSubGroups` — sub-groups under **Be Ngua Yemi Kuaefami**
- `kokomiMunyuhiSubGroups` — sub-groups under **Kɔkɔmi Munyuhi**
- `hiddenCategoryNames` — categories shown under a section instead of the flat list
- `singlePrayerSubGroups` — sub-groups that open a prayer directly

When adding a category, update `categories.dart` and the matching section builder
in `lib/screens/home_screen.dart`.

## Audio and word highlighting (experimental)

Word-by-word highlighting uses a timing file whose path mirrors the audio path:

```
assets/audio/twi/twi_prayers/Nnianim_Wamanehunu.mp3
    -> assets/timings/twi/Nnianim_Wamanehunu.json
```

Timing file format:

```json
{
  "audioFile": "Nnianim_Wamanehunu.mp3",
  "duration": 11.905,
  "segments": [
    { "id": "1", "text": "W'amanehunu nyinaa", "start": 2.161, "end": 3.721 }
  ]
}
```

Highlighting is **currently disabled** in `lib/screens/prayer_detail_screen.dart`
(the `_loadTiming()` call and `_positionSub` listener are commented out) until
every prayer has a timing file. Only one sample timing file exists today:
`assets/timings/twi/Nnianim_Wamanehunu.json`.

## Building for release

The version is set in `pubspec.yaml` (`3.0.0+1`). Android package identity is
`com.armyoflight.onyamenkae` (`android/app/build.gradle.kts`).

```bash
flutter build appbundle --release   # Play Store upload
flutter build apk --release         # direct install / testing
```

> **Note:** release builds are currently signed with the debug key. Create a
> keystore before publishing.

<details>
<summary>Setting up a release keystore</summary>

```bash
keytool -genkey -v -keystore upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `android/key.properties` (already gitignored):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=../upload-keystore.jks
```

Then wire a `signingConfigs.release` block into `android/app/build.gradle.kts`
and use it for the `release` build type.

</details>

**iOS**

- Display name is set in `ios/Runner/Info.plist`
- Open `ios/Runner.xcworkspace` in Xcode for signing and archiving

**Launcher icons**

Icons are generated from `assets/icon/app_icon.png`:

```bash
dart run flutter_launcher_icons
```

## Tests

- `flutter analyze` — no issues
- `flutter test` — 15 tests
  - `test/seed_data_test.dart` — seed matching rules and end-to-end sync against an in-memory SQLite database
  - `test/widget_test.dart` — app bootstrap and the database-ready provider

## Development tools

`tools/` contains one-off maintenance scripts (encoding repair, category
replacement, JSON inspection). They are development aids and are not bundled
with the app.

## Repository

<https://github.com/Effendi-lab/OnyameNkae>
