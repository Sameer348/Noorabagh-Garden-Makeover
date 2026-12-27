#!/bin/sh
# Makes every sound, and turns the two tunes into m4a.
set -e
cd "$(dirname "$0")/.."
dart run tool/audio.dart
for t in home puzzle; do afconvert -f m4af -d aac -b 96000 assets/audio/$t.wav assets/audio/$t.m4a && rm assets/audio/$t.wav; done
