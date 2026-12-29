# RogerTag

RogerTag is a local-first study-aid application that links handwritten short codes on physical paper notes to digital media -- including local photos & videos, links, documents and text notes.

## Features

- **OCR Tag Scanning:** Uses the device camera and Google ML Kit text recognition to scan handwritten 4-character alphanumeric tags directly from paper.
- **Unambiguous Code Generation:** Generates codes using a 26-character safe alphabet (`ABCDEFGHJKMNPQRTWXY2346789`, excluding lookalikes such as `0`/`O` and `1`/`I`), yielding `26^4 = 456,976` unique combinations prefixed with `#`.
- **Single-Character Fuzzy Matching:** Automatically corrects a 1-character OCR misread when there is a single unambiguous match among saved tags.
- **Multi-Media Tag Containers & Reordering:** Each tag code stores a title and a list of attached media items that can be reordered by holding and dragging:
  - `image` — local photos picked from the gallery or captured via camera, with thumbnail display and pinch-to-zoom preview (`InteractiveViewer`)
  - `video` — local videos/recordings picked from gallery or captured via camera, with inline playback via `LocalVideoPlayerDialog`
  - `document` — local documents (`pdf`, `docx`, `txt`, `zip`, `pptx`, etc.) picked via `file_picker` and opened in the system's native viewer via `open_filex` (URL-based documents remain supported via `url_launcher`)
  - `link` — external URLs opened via `url_launcher`
  - `note` — inline text notes
- **Favorite Tags & Filtering:** Star important tags from either the home screen or tag detail header to pin them to the top of the list, and toggle the **Favorites** filter chip to view only starred tags.
- **Offline Persistence & Bin:** Stores tag metadata (including `isFavorite` and attachment array order) as JSON in `shared_preferences` under `rogertag_saved_tags` (with automatic migration from legacy single-URL entries) and deleted entries under `rogertag_bin` with 30-day retention, restoration, and automatic file cleanup. Attached files are copied into the app's documents directory under `rogertag_images/`, `rogertag_videos/`, and `rogertag_docs/` so they persist across restarts.
- **App Themes:** 14 and growing library of app themes to choose from varying from AMOLED Dark to Light themes.

## Project Structure

```text
rogertag/
├── lib/
│   ├── main.dart                                 # App entry point & RogerTagApp
│   └── appearance/
│   │   ├── app_fonts.dart                        # Fonts
│   │   └── app_themes.dart                       # Themes
│   └── core/
│   │   └── app_settings.dart                     # Global App Settings
│   ├── models/
│   │   ├── binned_entry.dart                     # BinnedEntry model & 30-day expiry logic
│   │   ├── media_item.dart                       # MediaItem model & icon/label/local helpers
│   │   └── roger_tag.dart                        # RogerTag model & JSON serialization
│   ├── screens/
│   │   ├── bin_screen.dart                       # 30-day Bin for restoring or permanently deleting tags/items
│   │   ├── font_settings_screen.dart             # Font choice screen
│   │   ├── how_to_use.dart                       # Guide for users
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
│       ├── fonts/                                # Default font assets
│       └── logo/                                 # Logo assets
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
- `url_launcher` — opening external links and web-hosted documents
- `image_picker` — gallery and camera image/video selection
- `file_picker` — selecting local document attachments
- `open_filex` — opening local images, videos and documents in the system viewer
- `path_provider` — permanent local storage directories for attached media
- `fc_native_video_thumbnail` — generating and caching local video preview thumbnails
- `path` — cross-platform file path joining (used for the video_thumbs/ cache directory)
- `package_info_plus` — reading app version and build metadata dynamically from 'pubspec.yaml'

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

## Usage

1. Tap **New Tag** to generate a 4-character code (e.g., `#A4K9`), enter a title, and optionally attach your first media item.
2. Write the generated code onto your notebook or physical paper.
3. Tap **Scan** to read the code with your camera, or type it manually into the lookup field.
4. Tap any tag card to view, open, edit, add, reorder or remove attached media items. Deleted tags and attachments move to the **Bin** for 30 days before permanent removal.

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
