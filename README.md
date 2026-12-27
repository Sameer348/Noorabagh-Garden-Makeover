# Noorabagh: Cafe Makeover

![Feature graphic](store/feature_graphic_1024x500.png)

A cozy match-3 and cafe makeover game for Android and iOS, made with Flutter. Restore Aunt Odette's cafe with Biscuit the cat. It works offline and has no ads, purchases, accounts or data collection.

| | | | |
|---|---|---|---|
| ![Street front](store/screenshots/play_phone/1.png) | ![Puzzle](store/screenshots/play_phone/2.png) | ![Styles](store/screenshots/play_phone/3.png) | ![Chain reaction](store/screenshots/play_phone/5.png) |

- 90 match-3 levels with crates, stains, creeping milk foam and cakes to bring down
- Six areas with eight jobs each, in three styles
- All art is drawn in code and all sound is synthesised in Dart, so there are no outside assets except two open fonts

**Package name and bundle ID:** `com.noorabagh.gardenmakeover.match3game`

[Website](https://sameer348.github.io/Noorabagh-Cafe-Makeover/) · [Privacy policy](https://sameer348.github.io/Noorabagh-Cafe-Makeover/privacy.html) · [Google Play listing](store/listing/google_play.md) · [App Store listing](store/listing/app_store.md) · [Policy text](store/privacy_policy.txt)

## Run and test

```bash
flutter run
```

```bash
flutter test
```

## Tools

| Command | What it does |
|---|---|
| `dart run tool/tune.dart` | A bot plays every level and sets its number of moves |
| `flutter test tool/art.dart` then `python3 tool/flat.py` | Icons, banner and website pictures |
| `flutter test tool/shots.dart` then `python3 tool/flat.py` | Captioned store screenshots |
| `dart run tool/site.dart` | Website and policy text, from `lib/legal.dart` |
| `flutter run --profile -t tool/autoplay.dart` | The game plays itself on a device and prints frame times |

GitHub Actions tests and builds every push. Release signing uses `android/key.properties`, which is never committed.

The code, art, story and music are all rights reserved. The fonts, Literata and Figtree, are under the SIL Open Font License (`assets/fonts/OFL.txt`).
