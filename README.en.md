[Español](README.md) · **English** · [Portfolio case study](https://cristobal-nanjari.vercel.app/en/projects/collectibles-app) · [Download APK (Releases)](https://github.com/cristobal-nan/laminitas-tracker/releases)

# Laminitas Tracker (`album_tracker`)

An **offline** mobile application built with **Flutter and Dart** to track all **980 stickers** of the **FIFA World Cup 2026** album (48 national teams + FWC), with no external servers or required user accounts. Built to solve real-world friction during in-person sticker swaps (inconsistent WhatsApp lists, reserved stickers, Update Set replacements, and collectors using different apps).

Beyond basic checklist tracking, it features a **binary QR interoperability protocol**, an **Update Set rule engine** for 118 uncalled players, golden variant and granular per-sticker reservation flags, a WhatsApp text-list comparator, collector expense tracking, and a portable text backup format (`LAMINITAS_BACKUP_V5`).

**Current version:** `1.9.0+138` · **Platform:** Android (tested & published; iOS not validated) · **Download:** [APK v1.9.0 on GitHub Releases](https://github.com/cristobal-nan/laminitas-tracker/releases/tag/v1.9.0)

---

## App Screenshots

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/01-dashboard.jpg" width="210" alt="Dashboard showing overall progress, unique stickers, missing, duplicates, and efficiency" />
      <br />
      <sub><strong>Dashboard:</strong> overall progress, duplicates, efficiency, and group breakdown.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/02-album.jpg" width="210" alt="Album view with quick flag scroller and quarantine status indicators" />
      <br />
      <sub><strong>Album:</strong> fast flag scroller, pasted states, and quarantine alerts.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/03-update-set.jpg" width="210" alt="Update Set tracking for the 118 replaced players" />
      <br />
      <sub><strong>Update Set:</strong> tracking for all 118 official replacements and queued copies.</sub>
    </td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/04-qr-exchange.jpg" width="220" alt="Exchange screen featuring QR interoperability, free trade, and text comparator" />
      <br />
      <sub><strong>QR & Text Exchange:</strong> interoperable binary payload, camera/gallery scanning, and list matching.</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/05-expenses.jpg" width="220" alt="Expense tracking with net spend, gross spend, sales revenue, and average cost per new sticker" />
      <br />
      <sub><strong>Expense Tracking:</strong> net/gross spend, sales, cost per pack, and real cost per new sticker.</sub>
    </td>
  </tr>
</table>

---

## Key Features

- **Full offline catalog (980 stickers):** 48 teams grouped by tournament groups plus `FWC`, persisted locally across **5 Hive boxes** (`teams_box`, `stickers_box`, `settings_box`, `transactions_box`, `swap_transactions_box`) with idempotent startup migrations.
- **Cross-app QR interoperability:** encodes and scans profile QRs (`⋋~...`) and transaction QRs (`;⋋~...`) compatible with *Figuritas App* (independent implementation, with no affiliation or compatibility guarantee across future versions of third-party apps), supporting both live camera scanning (`mobile_scanner`) and gallery image imports (`image_picker`).
- **Update Set rule engine (118 replacements):** supports 4 configurable modes (`none`, `quarantine`, `quarantineSimple`, `exclusion`) backed by [`UpdateSetData`](lib/services/update_set_data.dart), warning before pasting uncalled players and automatically recalculating missing, duplicate, and trade-eligible counts.
- **Golden variants & granular per-sticker flags:** independent tracking for golden copies (`goldCount` on sticker #13 / promotional mode) and fine-grained flags (`isNotPastedYet`, `isExchangeableWhenNotPasted`, `isNotToExchange`, `wantsExtraCopy`) to protect reserved stickers when exporting or trading.
- **WhatsApp text-list comparator:** parses plain-text sticker lists to compute both *what I can give* and *what they can give* automatically.
- **Collector financial tracking:** logs pack purchases, loose stickers, and sales; computes gross spend, revenue, net spend, and average cost per pack, per sticker, and per unique new sticker.
- **Cloud-free portable backup (`LAMINITAS_BACKUP_V5`):** serializes profile settings, full inventory, per-sticker flags, and transactions into a compact text string for manual export/import.

---

## Binary QR Interoperability Protocol

Implemented in [`lib/services/export_service.dart`](lib/services/export_service.dart):

1. Maps all 980 stickers to deterministic bit indices (`FWC` + 48 teams in canonical order of 20 stickers each) across **two 125-byte bitsets** (1,000 bits): one for **missing stickers** (`inventoryBytes`) and one for **available duplicates** (`duplicatesBytes`, excluding reserved or quarantined copies).
2. Compresses each bitset with **GZIP** and zeroes out the `MTIME` header bytes (`4..7`) for deterministic payloads.
3. Encodes both compressed payloads in **Base64** and prefixes them as a profile QR (`⋋~<inv>;<dup>`) or transaction QR (`;⋋~<receive>;<give>`), keeping the resulting QR dense enough to stay fast and reliable to scan.

---

## Tech Stack & Versions

| Category | Technology / Package | Version (`pubspec.yaml`) |
| :--- | :--- | :--- |
| Framework & Language | Flutter · Dart SDK | `^3.7.2` |
| State Management | `flutter_riverpod` | `^2.6.1` |
| Local Persistence | `hive` · `hive_flutter` | `^2.2.3` · `^1.1.0` |
| Routing | `go_router` | `^14.7.2` |
| QR & Scanning | `qr_flutter` · `mobile_scanner` · `image_picker` | `^4.1.0` · `^7.2.0` · `^1.2.1` |
| UI & Quality | Material Design (Slate/Indigo dark theme) · `flutter_lints` · `flutter_test` | `^5.0.0` |

---

## Architecture & Folder Structure

```text
.
├── android/                           # Android configuration (compileSdk 36, minSdk 23)
├── docs/screenshots/                  # Screenshots used in documentation
├── lib/
│   ├── main.dart                      # Hive initialization and ProviderScope bootstrap
│   ├── models/                        # Sticker (context rules), Team, Transaction, SwapTransaction
│   ├── providers/
│   │   └── sticker_provider.dart      # Centralized reactive state with Riverpod
│   ├── screens/                       # Dashboard, Album, Expenses, Exchange, Quarantine, Scanner & Profile
│   ├── services/
│   │   ├── storage_service.dart       # 5 Hive boxes, initial seed, and versioned migrations
│   │   ├── export_service.dart        # GZIP+Base64 QR bitsets, text comparator, and V5 backup
│   │   ├── mock_data.dart             # Base catalog of 980 stickers across 48 teams + FWC
│   │   └── update_set_data.dart       # Official map of 118 replacements and UpdateSetMode enum
│   └── theme/
│       └── app_theme.dart             # Slate/Indigo dark palette and semantic status colors
├── test/
│   ├── business_logic_test.dart       # Unit tests for quarantine rules, backup V5, and matching
│   └── widget_test.dart               # Baseline test suite compilation check
└── pubspec.yaml
```

---

## Requirements, Running & Testing

### Requirements
- Stable **Flutter** with **Dart SDK `^3.7.2`**
- **Android SDK** (`minSdk 23` / `compileSdk 36`). *Note: built and tested exclusively on Android; iOS has not been validated.*

### Local Setup & Run

```bash
git clone https://github.com/cristobal-nan/laminitas-tracker.git
cd laminitas-tracker
flutter pub get
flutter run
```

### Validation & Build

```bash
flutter test                  # Unit test suite (5/5 passing as of 2026-11-26)
flutter analyze               # Static Dart/Flutter analysis
flutter build apk --release   # Build Android APK (uses debug signing by default in build.gradle.kts)
```

> Note: [`android/app/build.gradle.kts`](android/app/build.gradle.kts) defaults to `debug` signing for convenient local builds. For store distribution, configure your own `key.properties` (already ignored via `android/.gitignore`).

---

## Author & Licensing

- **Author:** **Cristóbal Nanjarí** — [Portfolio](https://cristobal-nanjari.vercel.app/en) · [Case study](https://cristobal-nanjari.vercel.app/en/projects/collectibles-app) · [GitHub](https://github.com/cristobal-nan)
- **License:** all rights reserved by the author unless a `LICENSE` file is added to the repository (published for portfolio code review). This is an independent project with no official affiliation with FIFA or Panini.
