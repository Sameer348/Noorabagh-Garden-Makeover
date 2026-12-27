# Noorabagh: Garden Makeover

![Feature graphic](store/feature_graphic_1024x500.png)

A match-3 and garden makeover game for Android and iOS, made with Flutter. Matches dig the soil, a spring runs through the channels you open, and buried bulbs bloom. It works offline and has no ads, purchases, accounts or data collection.

| | | | |
|---|---|---|---|
| ![Gate Court](store/screenshots/play_phone/1.png) | ![Puzzle](store/screenshots/play_phone/2.png) | ![Styles](store/screenshots/play_phone/3.png) | ![Chain reaction](store/screenshots/play_phone/5.png) |

- 90 match-3 levels with soil, water, clay jars, bindweed and koi
- Six gardens with six jobs each, in three styles
- All art is modelled and rendered by the scripts in `render/`, and all sound is synthesised by `tool/audio.dart`. The only outside assets are two open fonts (`assets/fonts/OFL.txt`)

**Package name and bundle ID:** `com.noorabagh.gardenmakeover.match3game`

[Website](https://sameer348.github.io/Noorabagh-Garden-Makeover/) · [Privacy policy](https://sameer348.github.io/Noorabagh-Garden-Makeover/privacy.html) · [Google Play listing](store/listing/google_play.md) · [App Store listing](store/listing/app_store.md) · [Policy text](store/privacy_policy.txt)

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
| `gh workflow run art.yml -f what="0 1 2 3 4 5 pieces people icon"` | Renders the art with Blender on GitHub |
| `python3 tool/spots.py DIR` | Writes where each rendered layer sits, from the render's JSON files |
| `python3 tool/art.py MOTI.webp` | Icons, banner and website pictures from the renders |
| `sh tool/audio.sh` | Every sound and both tunes (macOS) |
| `dart run tool/tune.dart` | A bot plays every level and sets its number of moves |
| `flutter test tool/shots.dart` | Captioned store screenshots |
| `dart run tool/site.dart` | Website and policy text, from `lib/legal.dart` |
| `flutter run --profile -t tool/autoplay.dart` | The game plays itself on a device and prints frame times |

Release signing uses `android/key.properties`, which is never committed.
