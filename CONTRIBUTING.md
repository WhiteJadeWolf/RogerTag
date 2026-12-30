# Contributing to RogerTag

Thanks for taking the time to contribute to **RogerTag** <3 Every bug report, feature suggestion, documentation tweak, and pull request helps make the app better.

## Ways to Contribute

- **Report bugs:** Open an [issue](https://github.com/WhiteJadeWolf/RogerTag/issues) with steps to reproduce, expected vs. actual behavior, and your device/OS details.
- **Suggest improvements:** Open an issue first to discuss new features, UI changes, or architectural ideas before investing time in a large pull request.
- **Wait for confirmation:** Do not push anything before confirmation from maintainers. Communicate before working.
- **Submit pull requests:** Submit your PR once given the green light.

## Development Setup

### Prerequisites

- **Flutter SDK** (stable channel) with Android, iOS, or desktop toolchain configured
- **Git**
- A physical Android/iOS device is recommended for testing live camera previews and Google ML Kit OCR scanning

### Getting Started

1. Fork the repository on GitHub and clone your fork locally:
   ```bash
   git clone https://github.com/<your-username>/RogerTag.git
   cd RogerTag
   ```
2. Add the upstream remote:
   ```bash
   git remote add upstream https://github.com/WhiteJadeWolf/RogerTag.git
   ```
3. Install dependencies and run the app:
   ```bash
   flutter pub get
   flutter run
   ```

## Making Changes

1. Create a descriptive branch from `main`:
   ```bash
   git checkout -b fix/short-description
   ```
   *(Use prefixes like `feat/`, `fix/`, `docs/`, `refactor/`, or `chore/`.)*
2. Keep changes focused and minimal -- avoid unrelated edits or modifying generated files unless necessary.
3. Follow the existing [project layout](https://github.com/WhiteJadeWolf/RogerTag#project-structure)

### Icons & Splash Assets

If you modify assets under `assets/logo/`, regenerate platform icons and splash screens before committing:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

### Secrets & Signing Files

Do **not** commit keystore files (`*.jks`), `key.properties`, or local environment files. Ensure they remain ignored by `.gitignore`.

## Testing & Verification

Before opening a pull request, run the following checks from the project root:

```bash
flutter analyze
```
> [!NOTE]
> There are plans to push some tests in the upcoming weeks. You can also contribute some. If while contributing, you encounter some tests in test/ folder, please verify that every test passes by running `flutter test` before committing.

If you changed Android/iOS native configuration or `pubspec.yaml` metadata, do a full rebuild rather than relying on hot reload.

## Commit & Pull Request Guidelines

- Write clear, concise commit messages (e.g., `fix: handle empty OCR result in scanner`, `docs: update build steps`).
- Push your branch to your fork and open a pull request against `main`.
- In your PR description, include:
  - What changed and why
  - Any related issue number (e.g., `Fixes #12`)
  - Screenshots or short screen recordings for UI changes
  - Confirmation that `flutter analyze` and `flutter test` pass

## Questions?

Feel free to open a discussion or issue on [GitHub](https://github.com/WhiteJadeWolf/RogerTag/issues). You can also [mail me](mailto:rogertag.dev@gmail.com) to discuss about any issue regarding this project. Thanks again for contributing!
