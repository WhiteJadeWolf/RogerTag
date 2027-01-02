# <img src="assets/logo/RogerTag_curved_1024.png" alt="RogerTag logo" width="48" align="absmiddle" />  RogerTag

[GitHub](https://github.com/WhiteJadeWolf/RogerTag) • [Releases](https://github.com/WhiteJadeWolf/RogerTag/releases/latest) • [Issues](https://github.com/WhiteJadeWolf/RogerTag/issues) • [Contributing](CONTRIBUTING.md)

RogerTag is a free, open-source, local-first (study-aid) application that links handwritten short codes on physical paper notes to digital media — including local photos & videos, links, documents, and text notes — with no internet connection or cloud account required.

- [About](#about)
- [Features](#features)
- [Screenshots](#screenshots)
- [Download](#download)
- [Compatibility](#compatibility)
- [How It Works](#how-it-works)
  - [How to Write a Tag Properly](#how-to-write-a-tag-properly)
- [Project Structure](#project-structure)
- [Dependencies](#dependencies)
- [Getting Started](#getting-started)
- [Usage](#usage)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
  - [Bug Fixes and Improvements](#bug-fixes-and-improvements)
- [Troubleshooting](#troubleshooting)
- [Building](#building)
  - [Android](#android)
  - [iOS](#ios)
- [Contributors](#contributors)

[![Ko-fi](https://img.shields.io/badge/Ko--fi-Support%20RogerTag-F5DABF?style=for-the-badge&logo=kofi&logoColor=1E1E1E)](https://ko-fi.com/WhiteJadeWolf)

## About

RogerTag bridges physical notes, sheets and workspaces with your digital files. Create a tag in the app, write its unambiguous 4-character `#` code on paper, and scan it anytime with your camera to jump straight to its attached media, documents, notes, or links. All OCR processing and data storage happen entirely on your device.

## Features

- **OCR Tag Scanning:** Uses the device camera and Google ML Kit text recognition to scan handwritten 4-character alphanumeric tags directly from paper.
- **Unambiguous Code Generation:** Generates codes using a 26-character safe alphabet (`ABCDEFGHJKMNPQRTWXY2346789`, excluding lookalikes such as `0`/`O` and `1`/`I`), yielding `26^4 = 456,976` unique combinations prefixed with `#`.
- **Single-Character Fuzzy Matching:** Automatically corrects a 1-character OCR misread when there is a single unambiguous match among saved tags.
- **Multi-Media Tag Containers & Reordering:** Each tag stores a title and a list of attached media items that can be reordered by holding and dragging:
  - `image` — local photos picked from the gallery or captured via camera, with thumbnail display and pinch-to-zoom preview
  - `video` — local videos/recordings picked from gallery or captured via camera, with inline playback
  - `document` — local documents (`pdf`, `docx`, `txt`, `zip`, `pptx`, etc.) opened in the system's native viewer (URL-based documents are also supported)
  - `link` — external URLs opened in the browser
  - `note` — inline text notes
- **Favorite Tags & Filtering:** Star important tags from either the home screen or tag detail header to pin them to the top of the list, and toggle the **Favorites** filter chip to view only starred tags.
- **Offline Persistence, Backups & Bin:** Stores all data (including media files) locally on your device, with `.zip` backup/restore support and a 30-day **Bin** for restoring or permanently deleting tags and attachments.
- **App Themes & Fonts:** 14+ built-in themes ranging from AMOLED Dark to Light, plus customizable fonts.

## Screenshots

<p align="left">
  <img width="250" alt="rt_home" src="https://github.com/user-attachments/assets/f4005475-6c84-4ad4-90e7-826f64efd3ee" />
  &nbsp;&nbsp;
  <img width="250" alt="rt_scanner" src="https://github.com/user-attachments/assets/5ea38795-64c8-4e84-a48d-2505e2a3a761" />
  &nbsp;&nbsp;
  <img width="250" alt="rt_tag" src="https://github.com/user-attachments/assets/31418dc6-23da-4ab5-8bf1-5b5069cacc7c" />
</p>


## Download

Download the latest release directly from [GitHub Releases](https://github.com/WhiteJadeWolf/RogerTag/releases/latest).

| Android | iOS |
|---------|-----|
| [APK](https://github.com/WhiteJadeWolf/RogerTag/releases/latest) | Build from source (see [Building](#building)) |

## Compatibility

| Platform | Minimum Version | Note |
|----------|-----------------|------------------------------------------------------------------|
| Android  | 5.0 (API 21)    | Camera permission required for live scanning. Android 12+ splash screen supported. |
| iOS      | 13.0+           | Build locally via Xcode. |

## How It Works

1. **Create a Tag:** Add a new tag in RogerTag to generate a 4-character `#` code and attach photos, videos, documents, links, or notes.
2. **Write the Code:** Write the code onto your notebook, sticky note, or physical paper.
3. **Scan or Search:** Point the in-app camera at the code to open the tag instantly, or search manually by code or title.

### How to Write a Tag Properly

For the most reliable OCR detection:

- **Include the prefix:** Start with `#` (e.g., `#A4K9`).
- **Use 4 unambiguous uppercase characters:** Stick to the safe alphabet (`ABCDEFGHJKMNPQRTWXY2346789`) written clearly in dark ink on a light background.
- **Keep it flat and horizontal:** Align the code horizontally inside the scanner reticle.

| Example | Status | Reason |
|---------|--------|--------|
| `#A4K9` | Good   | Clear `#` prefix, uppercase safe-alphabet characters |
| `A4K9`  | Avoid  | Missing `#` prefix |
| `#a4k9` | Avoid  | Lowercase letters are harder for the scanner to match |

## Project Structure

```text
rogertag/
├── lib/
│   ├── main.dart                                 # App entry point & RogerTagApp
│   ├── appearance/
│   │   ├── app_fonts.dart                        # Fonts
│   │   └── app_themes.dart                       # Themes
│   ├── core/
│   │   └── app_settings.dart                     # Global App Settings
│   ├── models/
│   │   ├── binned_entry.dart                     # BinnedEntry model & 30-day expiry logic
│   │   ├── media_item.dart                       # MediaItem model & icon/label/local helpers
│   │   └── roger_tag.dart                        # RogerTag model & JSON serialization
│   ├── screens/
│   │   ├── bin_screen.dart                       # 30-day Bin for restoring or permanently deleting tags/items
│   │   ├── font_settings_screen.dart             # Font choice screen
│   │   ├── how_to_use_screen.dart                # In-app usage guide
│   │   ├── image_viewer_screen.dart              # In-app image viewer
│   │   ├── lookup_screen.dart                    # Home screen, fuzzy matcher, persistence, & tag creation
│   │   ├── scanner_screen.dart                   # Camera preview and ML Kit OCR scanning flow
│   │   ├── settings_screen.dart                  # Settings page
│   │   ├── tag_detail_screen.dart                # Tag detail view, media items list, & add/edit item dialogs
│   │   └── theme_settings_screen.dart            # Theme choice screen
│   ├── services/
│   │   ├── backup_service.dart                   # Export/Restore engine for tags, binned items, attachments as .zip file
│   │   └── media_file_service.dart               # Multi/single file picking, local storage, cleanup, & URL launcher
│   └── widgets/
│       ├── animations.dart                       # Reusable animations for UI
│       ├── confirm_delete_dialog.dart            # Reusable delete confirmation dialog
│       ├── floating_action_pill.dart             # Floating pill widget at the bottom
│       └── local_video_player_dialog.dart        # In-app dialog for playing local video attachments
├── test/
│   └── widget_test.dart                          # Widget tests
├── assets/
│   ├── fonts/                                    # Default font assets
│   ├── guide/                                    # How-To-Use image assets
│   └── logo/                                     # App icon and splash logo assets
├── android/                                      # Android runner & permissions
├── ios/                                          # iOS runner & permissions
├── web/                                          # Web platform runner
├── linux/ macos/ windows/                        # Desktop platform runners (auto-managed plugin registrants)
├── pubspec.yaml                                  # Project metadata & dependencies
└── README.md
```

## Dependencies

- `google_mlkit_text_recognition` — on-device OCR
- `camera` — live camera feed for scanning
- `shared_preferences` — local key-value JSON persistence
- `url_launcher` — opening external links
- `mailto:` for contact me (gmail)
- `image_picker` — gallery and camera image/video selection
- `file_picker` — selecting local document attachments
- `open_filex` — opening local images, videos and documents in the system viewer
- `path_provider` — permanent local storage directories for attached media
- `fc_native_video_thumbnail` — generating and caching local video preview thumbnails
- `path` — cross-platform file path joining (used for the `video_thumbs/` cache directory)
- `package_info_plus` — reading app version and build metadata dynamically from `pubspec.yaml`

**Dev Dependencies**

- `flutter_launcher_icons` — generating cross-platform app icons
- `flutter_native_splash` — generating themed native splash screens

## Getting Started

### Prerequisites

- Flutter SDK (with Android/iOS or desktop toolchain configured)
- A physical device is recommended for camera and OCR scanning

### Installation

```bash
git clone https://github.com/WhiteJadeWolf/RogerTag.git
cd RogerTag
flutter pub get
flutter run
```

To regenerate launcher icons and native splash screens after modifying assets under `assets/logo/`:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

> [!NOTE]
> After updating `version:` in `pubspec.yaml` or changing icon/splash assets, run a full rebuild (or uninstall and reinstall on Android) rather than a hot reload so native metadata and assets refresh properly.

## Usage

1. Tap **New Tag** to generate a 4-character code (e.g., `#A4K9`), enter a title and attach your media item.
2. Write the generated code onto your notebook or physical paper.
3. Tap **Scan** to read the code with your camera, or type it manually into the lookup field.
4. Tap any tag card to view, open, edit, add, reorder, or remove attached media items. Deleted tags and attachments move to the **Bin** for 30 days before permanent removal.

## Roadmap

- Multi-select attachment support for images, videos, and documents ✅
- Modularize codebase ✅
- Edit Media eg. notes in saved tags ✅
- Add local video file support ✅
- Add local document file support ✅
- Add confirmation dialog and 30-day Bin for deleting/restoring tags and attachments ✅
- Image cropping and contrast preprocessing to improve OCR accuracy on ruled paper ✅
- Search tags by tag titles ✅
- Export/backup of saved tags ✅
- Open With option for each attachment ✅
- App font selection ✅
- Improve UI animations ✅
- Add an 'Open Tag automatically' and a 'Open attachment' button (if tag contains single attachment) ✅
- Add a 'How to use' screen ✅
- Add app version, contact me, and source code link ✅
- Add app icon and splash screen ✅
- Publish on application stores (Google Play Store, App Store) 🟡
- IOS release 🟡

## Contributing

Contributions are welcome! Whether it's a bug fix, UI polish, or a new feature idea, feel free to get involved. Read the [Contributing Guide](CONTRIBUTING.md) for setup steps, project layout, and pull request guidelines.

### Bug Fixes and Improvements

- **Bug Fixes:** Open a pull request with a clear description of the issue, steps to reproduce, and how your fix resolves it.
- **Improvements:** Have an idea to make RogerTag better? Please open an [issue](https://github.com/WhiteJadeWolf/RogerTag/issues) first to discuss it.

## Troubleshooting

| Issue | Platform | Solution |
|-------|----------|----------|
| Scanner doesn't recognize a handwritten tag | Any | Ensure the tag starts with `#`, uses 4 uppercase characters in dark ink on a light background, and is aligned horizontally inside the reticle. Use manual code or title search as a fallback. |
| Deleted tag or attachment isn't gone permanently | Any | Deleted items stay in the **Bin** for 30 days before automatic cleanup. Open the Bin to restore or permanently delete them. |
| App icon or splash screen didn't update after editing assets (dev) | Android | Uninstall the previous build from your device before running `flutter run` (Android aggressively caches launcher icons and splash drawables). |
| App version still shows the old value (dev) | Any | Run a full rebuild/restart instead of hot reload after bumping `version:` in `pubspec.yaml`. |

## Building

Run these commands from the project root to build release binaries.

### Android

Traditional APKs

```bash
flutter build apk --split-per-abi
```

AppBundle for Google Play

```bash
flutter build appbundle
```

### iOS

```bash
flutter build ipa
```

## Contributors

<a href="https://github.com/WhiteJadeWolf/RogerTag/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=WhiteJadeWolf/RogerTag" alt="RogerTag Contributors"/>
</a>
