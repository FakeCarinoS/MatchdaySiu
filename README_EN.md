# MatchdaySiu

[简体中文](README.md) | [English](README_EN.md)

[![Platform](https://img.shields.io/badge/Platform-HarmonyOS%2026.0.0-orange)](https://github.com/FakeCarinoS/MatchdaySiu)
[![Android](https://img.shields.io/badge/Android-MatchdaySiu--Android-3DDC84?logo=android)](https://github.com/FakeCarinoS/MatchdaySiu-Android)
[![Language](https://img.shields.io/badge/Language-ArkTS-blue)](https://github.com/FakeCarinoS/MatchdaySiu)
[![UI](https://img.shields.io/badge/UI-ArkUI-green)](https://github.com/FakeCarinoS/MatchdaySiu)
[![API](https://img.shields.io/badge/API-26-informational)](https://github.com/FakeCarinoS/MatchdaySiu)
[![Version](https://img.shields.io/badge/Version-0.2.1-blue)](https://github.com/FakeCarinoS/MatchdaySiu/releases)
[![License](https://img.shields.io/badge/License-Apache%202.0-lightgrey)](LICENSE)

A native HarmonyOS (ArkTS + ArkUI) app for football fixtures, standings and your favourite club's hub. It is ported from the author's Rust + egui desktop app `rust-app`. It bundles the full season snapshot of Europe's top five leagues, the EFL Championship and the Champions League, works fully offline, refreshes live data from ESPN (including a live match centre), supports daily snapshot updates, match weather, EUR/CNY reference rates, player radar/career insights, and exports fixtures to an `.ics` calendar.

## Companion Apps

- **Android**: [MatchdaySiu-Android](https://github.com/FakeCarinoS/MatchdaySiu-Android) — an independent native port built with Kotlin + Jetpack Compose that has reached feature parity with the main screens (Home, Fixtures, Standings, Squad, Team Data, Club, News, Profile and Settings). Requires Android 8.0+, and keeps the bundled offline snapshot, ESPN live refresh with local cache, system calendar reminders, `.ics` export and the Chinese / English UI.

## Screenshots

| Home | Fixtures | Match details |
|:---:|:---:|:---:|
| ![Home](docs/screenshots/home.jpg) | ![Fixtures](docs/screenshots/fixtures.jpg) | ![Match details](docs/screenshots/match-detail.jpg) |

| Standings | Squad | Team data |
|:---:|:---:|:---:|
| ![Standings](docs/screenshots/standings.jpg) | ![Squad](docs/screenshots/squad.jpg) | ![Team data](docs/screenshots/teamdata.jpg) |

| Club | News | Settings |
|:---:|:---:|:---:|
| ![Club](docs/screenshots/club.jpg) | ![News](docs/screenshots/news.jpg) | ![Settings](docs/screenshots/settings.jpg) |

## Table of Contents

- [Companion Apps](#companion-apps)
- [Features](#features)
- [Responsive Design](#responsive-design)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Requirements](#requirements)
- [Getting Started](#getting-started)
- [Permissions](#permissions)
- [Data Notes](#data-notes)
- [Differences from the Desktop Version](#differences-from-the-desktop-version)
- [Related Docs](#related-docs)
- [Acknowledgements](#acknowledgements)
- [Contributing](#contributing)
- [Disclaimer](#disclaimer)
- [License](#license)

## Features

| Module | Description |
|---|---|
| Home | Club overview, next match, recent results, league position, top scorers, squad and shortcut cards; home cards and bottom navigation are customizable |
| Fixtures | 2,448 matches across the top five leagues, the EFL Championship and the Champions League; list and month calendar views; filters by competition, status and home team; date selection on the calendar filters the list; tap a match for score, venue and a full event timeline sheet |
| Standings | Full tables for LaLiga, Premier League, Bundesliga, Serie A, Ligue 1, EFL Championship and Champions League; home team row highlighted; Champions League / Europa League / promotion play-off / relegation zones marked |
| Squad | Pitch formation map for the regular XI and the last match XI (drawn from original coordinates), player profiles and bench |
| Team Data | Domestic and Champions League record cards, goals for/against per game vs. league average, top three for goals / assists / cards / market value, total squad value, transfers in and out |
| Club | Club profile (full name, city, stadium capacity, coach, squad size, total value, website, primary colour) and trophy room |
| News | Embedded news feed; unread badges and read state persisted; in-app Web reader (hides clutter, follows font scale) with the system browser as a secondary option |
| Live streams | Share a live page from the browser or paste a link and attach it to a match; watch from match details in a full-screen in-app Web player (with browser fallback); manage saved links from Me |
| Settings | Chinese / English, searchable grouped settings with value summaries, five themes with paired light/dark palettes and follow-system mode, accent colour (theme/preset/club/wallpaper), background presets/custom photo/veil/ambient glow, three density levels, line height and text size, reduce motion and haptic toggles, layout presets and home card/navigation/shortcut ordering and visibility, portable backup export/import, live status, proxy/mirror, `.ics` export, scoped reset to defaults |

- **Offline first**: all static data (fixtures, standings, squads, players, news snapshot, club and league crests) is bundled in `rawfile`, so the app is fully usable on first launch.
- **Live updates**: scores, standings and news are refreshed through a pluggable `MatchProvider` (currently `EspnProvider`, with automatic ESPN / mirror fallback) and cached in the app sandbox; screens show the data timestamp.
- **Home team in sync**: switching the home team refreshes Home, Fixtures, Standings, Squad, Team Data, Club and News together.
- **Calendar integration**: write matches to the system calendar with kick-off reminders, or export your club's fixtures as an `.ics` file.

## Responsive Design

- **Adaptive layout**: wide screens (≥ 820vp, tablet / 2-in-1) use a side navigation bar plus content area; phones use a seven-item bottom navigation bar.
- **Window modes**: full screen, split screen and floating window supported; minimum window size 360 × 480vp.
- **Internationalization**: built-in Chinese / English, switchable instantly in Settings.
- **Themes & personalization**: five built-in themes with paired light/dark palettes and follow-system mode; accent colour, background presets, custom wallpaper, three density levels, text size/line height, reduce motion, haptics and layout presets all preview live and persist.

## Architecture

- **Language & framework**: ArkTS + ArkUI declarative UI, Stage model, API 26 (HarmonyOS 26.0.0).
- **State management**: `@ComponentV2` + `@ObservedV2` / `@Trace` throughout; global state lives in `model/Store.ets`.
- **Local persistence**: `@kit.ArkData` preferences (`matchday`) for settings, read state, search history and FX rate; `filesDir/live.json` caches live data and `filesDir/feed.json` caches daily snapshots.
- **Networking**: `@kit.NetworkKit` HTTP against ESPN score / standings / news / match-summary endpoints (with configurable mirror), Open-Meteo weather and Frankfurter exchange rates.
- **Files & export**: `@kit.CoreFileKit` for sandbox files, the system file picker for `.ics` export, and the system image picker for the background image.
- **Third-party dependencies**: `@ohos/lottie` (MIT) and `@pura/spinkit` (Apache-2.0) for loading/empty-state motion; `hypium` / `hamock` for tests.
- **Data pipeline**: `scripts/` provides Championship ingestion, Chinese-name merging, career/feed generation, icon generation and release helpers; `.github/workflows/` runs repository checks and the daily feed.

## Project Structure

```text
harmony-app/
├── AppScope/                              # App-level config and resources (bundle, layered icon, name)
├── entry/                                 # Main entry module
│   └── src/main/
│       ├── ets/
│       │   ├── common/                    # Theme, i18n, motion, buttons/chips, radar/line charts, status bar, weather, hints
│       │   ├── entryability/              # EntryAbility and deep-link/share parsing
│       │   ├── entrybackupability/        # Backup extension
│       │   ├── entryformability/          # Form card extension
│       │   ├── widget/                    # Form card pages
│       │   ├── model/                     # Types, Store, SettingsCodec, NameCatalog, ExploreSearch, Radar
│       │   ├── pages/                     # Page entry (Index.ets)
│       │   ├── service/                   # Live/LiveCenter/DataFeed/Fx/Weather/RefreshAll, providers, calendar/reminder/notify/LiveView/stream/ICS
│       │   └── view/                      # Home, Fixtures, Standings, Squad, Team Data, Club, News, Explore, Profile, Settings, insight panels
│       ├── test/                          # Hypium local tests
│       ├── resources/
│       │   ├── base/ dark/                # Strings, colors, icons, form resources
│       │   └── rawfile/
│       │       ├── data/                  # Bundled JSON snapshot (careers, timelines, etc.)
│       │       ├── logos/ logos_small/    # Club crests (120 clubs)
│       │       └── leagues/               # League logos (14 files, light and dark)
│       └── module.json5                   # Module config and permission declarations
├── feed/                                  # Daily update manifest/snapshot
├── scripts/                               # Ingestion, localization, career/feed/icon generation, release helpers
├── docs/                                  # Architecture/data/performance/release/design source (design/appicon.png)
├── .github/workflows/                     # CI checks and daily feed
├── build-profile.json5                    # Build config (remove signing info before publishing)
├── oh-package.json5                       # Project dependencies
└── hvigor/ hvigorfile.ts                  # Hvigor build scripts
```

## Requirements

| Item | Requirement |
|---|---|
| OS | HarmonyOS 26.0.0 (API 26) or later |
| Devices | phone / tablet / 2-in-1, or a matching emulator |
| IDE | DevEco Studio with API 26 support |
| Build | Hvigor + DevEco CLI (`devecocli`) |

## Getting Started

1. **Clone the repository**

   ```bash
   git clone https://github.com/FakeCarinoS/MatchdaySiu.git
   cd MatchdaySiu
   ```

2. **Open in DevEco Studio**
   - Dependencies are synced automatically on first open (`ohpm install`).
   - Go to `File > Project Structure > Signing Configs` and enable **Automatically generate signature** for debug signing.
   - Check `entry/src/main/module.json5` to confirm `deviceTypes` matches your target device.

3. **Build and run**
   - Connect a device or start an emulator, then click **Run**.
   - Or use the CLI:

     ```bash
     devecocli build
     devecocli run --skip-build
     ```

> This repository contains no signing certificates or passwords. The `signingConfigs` block in `build-profile.json5` is local debug information only — remove it or replace it with placeholders before pushing to a public repository.

### Download a build

The [Releases](https://github.com/FakeCarinoS/MatchdaySiu/releases) page provides a debug-signed HAP (`MatchdaySiu-v0.2.1-debug.hap`) for quick testing only. For official distribution, rebuild in DevEco Studio with your own signing configuration.

## Permissions

| Permission | Purpose |
|---|---|
| `ohos.permission.INTERNET` | Refresh live scores, standings and news |
| `ohos.permission.VIBRATE` | Haptic feedback for match reminders |
| `ohos.permission.PUBLISH_AGENT_REMINDER` | Publish fixture and kick-off reminders |
| `ohos.permission.READ_CALENDAR` / `ohos.permission.WRITE_CALENDAR` | Add matches to the system calendar and manage kick-off reminders (user initiated) |

## Data Notes

- **Bundled snapshot**: `rawfile/data` is a 2026/27 season snapshot generated on 2026-12-28 (UTC+8), with 2,448 matches (1,126 finished, 1,322 upcoming) covering LaLiga, Premier League, Bundesliga, Serie A, Ligue 1, EFL Championship and the Champions League.
- **Sources**: both the snapshot and the live endpoints come from ESPN's public pages / APIs; this app is not affiliated with ESPN, any club or any league.
- **Live cache**: live data is stored in the app sandbox at `filesDir/live.json` and never written back to the bundled snapshot; reset defaults or clear app data to reset.
- **Known limitations**: Football-Data.org and TheSportsDB sources are not integrated yet; Champions League ties without a determined pairing are not included.

## Differences from the Desktop Version

- Football-Data.org and TheSportsDB are not integrated yet; only ESPN and an ESPN mirror are supported (explained in Settings).
- Desktop-only options such as custom fonts, per-page theme overrides and icon skins are not ported.
- Match details use a bottom modal sheet (`bindSheet`) instead of the desktop dockable sidebar.

## Related Docs

- [Docs index](docs/README.md) (Chinese)
- [Architecture](docs/ARCHITECTURE.md) (Chinese)
- [Data notes](docs/DATA.md) (Chinese)
- [Scripts](scripts/README.md) (Chinese)
- [Daily feed](feed/README.md) (Chinese)
- [Changelog](CHANGELOG.md)
- [Third-party NOTICE](NOTICE)
- [Contributing](CONTRIBUTING.md)
- [Security policy](SECURITY.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)

## Acknowledgements

- The UI and interaction design are inspired by [MatchdaySiuuu](https://github.com/HyperPML/MatchdaySiuuu) (HTML version) by [HyperPML](https://github.com/HyperPML). Many thanks to the original author.
- The original project has not been published yet; the link above points to the author's repository. This project is an independent HarmonyOS (ArkTS + ArkUI) implementation.
- Data source: public ESPN pages and endpoints; see [Disclaimer](#disclaimer).

## Contributing

Issues and Pull Requests are welcome:

1. Fork the repository and create a feature branch: `git checkout -b feature/your-feature`
2. Follow the existing code style (ArkTS strict mode; no `any`, no dynamic property access).
3. Make sure `devecocli build` passes before submitting.
4. Open a Pull Request describing your change and how it was verified.

## Disclaimer

This project is for learning and personal use only. Team names, crests, league logos, players and news content shown in the app remain the property of ESPN, the clubs, the leagues and their respective rights holders. Rights holders may contact the maintainer for removal. Live endpoints are third-party public APIs and may change or become unavailable at any time.

## License

This project is licensed under the [Apache License 2.0](LICENSE).
