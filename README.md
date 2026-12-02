# Citation Assistant: UI demo

This is a **UI demo with sample data**. It shows the Flutter front end of a
researcher citation assistant: verbatim quotes with page and paragraph, APA
references, and a clearly marked machine explanation. Arabic-first, right to
left, with English, light and dark themes, from small phones to desktop.

**What this repo is not.** There is no search engine, no OCR, no ML model and
no server here. Every answer comes from a small in-process sample backend
(`lib/demo_api.dart`) with short synthetic text written for the demo. No book
or paper text, no user documents, no personal data and no secrets are in this
repository. Uploading a PDF only plays a fake progress bar.

## Why it exists

Free CI screenshots of the real UI on an Android emulator and an iOS
simulator, in Arabic and English, light and dark, phone and tablet.

## Run it

    flutter pub get
    flutter run              # DEMO=true is the default
    flutter test

To point the same UI at a real backend instead:
`flutter run --dart-define=DEMO=false --dart-define=API_BASE_URL=https://your-server`.

## Screenshot workflows (manual, Actions tab)

- `Android emulator screenshots`: phone (Nexus 6) and tablet (Nexus 9) on a
  KVM emulator.
- `iOS simulator screenshots`: iPhone and iPad simulators on a macOS runner.
  The iOS project files are generated in the job with `flutter create`.

Both run `integration_test/screens_test.dart` through `flutter drive` and upload
the PNGs as artifacts. Each screen is captured in ar-light, ar-dark, en-light
and en-dark: home, loading, results, quote page, no-match error card.

## Layout

- `lib/identity/`: the "Ink and Manuscript" visual identity as a reusable theme
  (see its README).
- `lib/demo_api.dart`: sample-data backend.
- `test/`: widget tests across six screen sizes, both languages and themes.

## Font

`assets/fonts/Amiri-Regular.ttf` is a subset of Amiri, licensed under the SIL
Open Font License 1.1 (https://openfontlicense.org). Amiri is by Khaled
Hosny.
