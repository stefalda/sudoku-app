# Project status — 2026-12-10

One repository, three parts:

| Part | Path | State |
| --- | --- | --- |
| Angular web app | `src/` | unchanged original |
| QQWing 1.3.4 in Dart | `sudoku_generator_dart/` | complete, API parity with the Java original |
| Sudoku app in Flutter | `sudoku_app_flutter/` | feature complete for the planned scope |

## QQWing 1.3.4 — Dart port

`lib/src/qqwing.dart` is a line-by-line port of `QQWing.java` (same heuristics, same
scan order, same log output), plus `bin/qqwing.dart`, the same CLI.

- Verified by a golden fixture of `--log-history --csv --stats` (identical line by
  line) and four puzzles solved with the exact expected solution.
- All 29 upstream shell tests (`qqwing-1.3.4/test/app/`) pass against the compiled
  Dart binary. On macOS `generate-compact.sh` and `generate-readable.sh` need a
  `wc` that does not pad its output: BSD `wc` prints `"      9"` and the shell
  script compares it as a string. Not a port issue.
- 50 Dart tests. `dart analyze` clean.
- Two Java-only bugs are not reproduced: `--difficulty any` (Java rejects it while
  its help promises it) and `--symmetry random` (Java can pick `RANDOM`, which
  means "no symmetry"). C++ and JS behave like this port.

## Sudoku app — Flutter

Package `sudoku_app`, application id `com.sfalda.sudoku`, GPL-2.0-or-later.

- Levels: Easy, Medium, Hard, Very Hard, Expert (mapped on the qqwing ratings).
- Notes (pencil marks), digit hints, error counter, undo (also undoes the
  leaderboard entry of a game that was finished by the undone move).
- Check: tells whether the filled cells match the solution without naming any
  cell; green when right, red when wrong.
- Theme: system / light / dark, remembered.
- Saved games: up to ten, each with a miniature of its grid, level, filled cells,
  date and hour; resume or delete (with confirmation).
- Leaderboard: completed games only, with level, errors, hints, playing time and
  date + hour. Time is counted only while a game runs in the foreground.
- Insert a puzzle: type with the number pad, paste 81 characters, or take a
  photo. The photo is drawn under the grid (opacity and pan/zoom), read with
  ML Kit on Android and iOS (on-device), deskewed, and the recognised digits are
  pre-filled for review; the difficulty is rated by qqwing or picked by hand.
- SOS: names and explains a technique for the current grid, highlighting the
  cells and stating the action ("Place 9 in R4C3", "Remove: R1C6 {2,4}").
  17 techniques, simplest first: naked single, hidden single, locked candidates,
  naked/hidden pair, naked/hidden triple, X-Wing, XY-Wing, Swordfish,
  Skyscraper, Empty Rectangle, W-Wing, Simple Coloring, Unique Rectangle,
  XY-Chain. It never solves for the player.
- English and Italian, `flutter_localizations` with ARB files; language chosen in
  the app and remembered.
- Launcher icons and native splash generated from `icons/Glossy Sudoku Puzzle
  Icon with Pencil.png`.
- 109 tests, `flutter analyze` clean.

## Verified

- Pixel 6 (Android 17), Xiaomi tablet (Android 16) and the Android emulator run
  the app, installed over wireless debugging.
- macOS desktop build compiles and runs.
- OCR measured on the sample photos in `examples/`: a straight crop of a printed
  grid is read exactly (33/33 digits), a sparse printed puzzle surrounded by page
  numbers and text gives 22 of 24 digits in the right cells, a page with several
  grids or a hand-filled grid is refused instead of guessed.
- Upstream QQWing shell suite: 29/29 (with the `wc` note above).

## Not verified

- iOS build and signing (no provisioning set up here); nothing runs on an iPhone
  or iPad yet.
- Windows and Linux builds.
- OCR accuracy beyond the sample photos (no large test set, no perspective
  correction yet).
- The SOS techniques are tested on crafted candidate sets, not on a corpus of
  real puzzles move by move.
- Release artefacts: only debug APKs were built and installed.

## Known limits

- OCR needs a single, roughly straight framed grid; strong perspective is not
  corrected, and a grid already filled in by hand is refused (the recogniser
  glues whole rows into words there). Desktop has no OCR: the photo is only a
  reference.
- SOS stops at XY-Chain: no ALS, Sue de Coq, AIC, forcing chains, no "next
  technique" browsing, and it trusts the player's notes (a wrong note can hide a
  deduction; it will never propose a digit that contradicts the solution).
- No cloud sync, no statistics beyond the leaderboard, no timer display during
  the game.

## Next steps, in order of value

1. Perspective correction for the photo import (homography from the grid) so
   tilted photos work too.
2. SOS: browse hints ("show me the next technique") and add the chain family
   (AIC/XY-Chain variants) behind a shared chain engine.
3. Release builds: signing, `--split-per-abi`, a Play Store listing; then iOS
   provisioning.
4. Collect more OCR samples and turn the tuning fixture into an automated check.
5. Optional: per-level statistics, cloud sync, a game timer.

## How to run

```bash
# QQWing library and CLI
cd sudoku_generator_dart && dart test && dart run bin/qqwing.dart --generate --one-line

# Flutter app
cd sudoku_app_flutter && flutter test && flutter run -d macos   # or -d <android device>

# Angular web app
npm install && ng serve
```
