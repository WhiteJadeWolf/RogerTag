# RogerTag

RogerTag is a local-first study-aid application that links handwritten short codes on physical paper notes to digital media -- including links, videos, documents, text notes, and local photos.

## Features

- **OCR Tag Scanning:** Uses the device camera and Google ML Kit text recognition to scan handwritten 4-character alphanumeric tags directly from paper.
- **Unambiguous Code Generation:** Generates codes using a 26-character safe alphabet (`ABCDEFGHJKMNPQRTWXY2346789`, excluding lookalikes such as `0`/`O` and `1`/`I`), yielding `26^4 = 456,976` unique combinations prefixed with `#`.
- **Single-Character Fuzzy Matching:** Automatically corrects a 1-character OCR misread when there is a single unambiguous match among saved tags. `(to be improved)`
- **Multi-Media Tag Containers:** Each tag code stores a title and a list of attached media items:
  - `image` — local photos picked from the gallery or captured via camera, with thumbnail display and pinch-to-zoom preview (`InteractiveViewer`)
  - `video` — local videos/recordings picked from gallery or captured via camera
  - `document` — external docs, slides, or cheat sheets
  - `link` — external URLs opened via `url_launcher`
  - `note` — inline text notes
- **Offline Persistence:** Stores tag metadata as JSON in `shared_preferences` under the key `rogertag_saved_tags`, with automatic migration from legacy single-URL entries. Attached images are copied into the app's documents directory under `rogertag_images/` so they persist across restarts.

## Project Structure

```text
rogertag/
├── lib/
│   ├── main.dart            # Data models, lookup/fuzzy matcher, persistence, UI screens
│   └── scanner_screen.dart  # Camera preview and ML Kit OCR scanning flow
├── test/                    # Widget and unit tests
├── android/                 # Android runner & permissions
├── ios/                     # iOS runner & permissions
├── linux/ macos/ windows/   # Desktop platform runners (auto-managed plugin registrants)
├── pubspec.yaml             # Project metadata & dependencies
└── README.md
```

## Dependencies

- `google_mlkit_text_recognition` — on-device OCR
- `camera` — live camera feed for scanning
- `shared_preferences` — local key-value JSON persistence
- `url_launcher` — opening links, videos, and documents externally
- `image_picker` — gallery and camera image selection
- `path_provider` — permanent local storage directory for attached images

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
4. Tap any tag card to view, open, add, or remove attached media items.

## Roadmap

- Edit Media eg. notes in saved tags 🟡
- Add local video file support ✅
- Delete orphaned image files from `rogertag_images/` when removing a tag or image item 🟡
- Image cropping and contrast preprocessing to improve OCR accuracy on ruled paper 🟡
- Export/backup of saved tags 🟡
- Add confirmation dialog for deleting tags or attachments in tags ✅
