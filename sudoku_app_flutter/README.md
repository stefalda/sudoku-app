# Sudoku — Flutter

Desktop and mobile version of the Angular sudoku app in `../src`, with the
puzzles generated locally by the Dart port of QQWing
(`../sudoku_generator_dart`). No network calls.

## Run

```bash
flutter run -d macos      # or: -d ios, -d android, -d windows, -d linux
```

## Build

```bash
flutter build macos       # --debug for a quick local build
flutter build apk
flutter build ios
```

## Test

```bash
flutter test
```

`test/generator_test.dart` generates a real puzzle for every level, so the test
run also proves the QQWing integration.

## Features

Same as the Angular app: level chooser (Easy, Medium, Hard, Very Hard, Expert),
notes (pencil marks), hints, error counter, and the game is saved and restored
on the next launch (`shared_preferences`).

- Theme: system, light or dark, chosen in the app bar (the icon shows the
  automatic mode) and remembered.
- Hints: select a cell, then press `?` to fill it with the solution value; the
  button is disabled when no editable cell is selected or the game is over, and
  every hint raises the hint counter.
- Confetti (custom painter, from the top edge) and a congratulations dialog when
  a puzzle is completed. Values placed by a hint pop, values typed by the player
  grow in.
- Save for later: puts the game aside (up to ten games, each with level, filled
  cells, playing time and the date and hour it was saved) and leaves the app
  ready for a new one; the level
  chooser and the menu open the list, where a game can be resumed (with a
  miniature of its grid) or deleted after a confirmation.
- Undo: takes back the last move, notes included, plus its error/hint counters;
  undoing the move that finished the game also removes its leaderboard entry.
- Check: says whether every filled cell matches the solution, without pointing
  at the wrong one; the message is green when right and red when wrong.
- SOS: names a technique that applies to the current grid and explains it on
  those cells, highlighting them. It never fills or solves anything. Techniques
  implemented, simplest first: naked single, hidden single, locked candidates
  (pointing and claiming), naked pair, hidden pair, naked triple, hidden triple,
  X-Wing, XY-Wing, Swordfish, Skyscraper, Empty Rectangle, W-Wing, Simple
  Coloring, Unique Rectangle, XY-Chain.
  The candidates are the digits allowed by row/column/box intersected with the
  player's notes, recomputed after every move, so a suggestion the player has
  acted on moves on. "Show candidates" draws them in the cells without notes,
  and the panel lists the candidates it is using for the pattern cells, so the
  claim can be checked.
  Every hint carries the pattern cells, the eliminations and, where the
  technique places a digit, the placement, so new techniques only need a
  detector and a text.
- Imported puzzles get the difficulty qqwing rates them with, or the level you
  pick in the entry screen.
- Insert puzzle: type the digits with the number pad, paste a line of 81
  characters, or take/pick a photo. The photo is drawn *under* the grid so the
  recognised digits can be checked cell by cell: the opacity button cycles
  35/55/80/0 %, and the move button lets you pan and zoom the photo (cell taps
  are disabled while moving). On Android and iOS the photo is read with
  ML Kit (on-device, no network) and the recognised digits are pre-filled for
  review, with the photo still on screen; on desktop the photo is a reference
  only. The puzzle is checked with qqwing and must be solvable with a unique
  solution.
  OCR works when a single grid is framed: a straight photo is read exactly, a
  mildly tilted one is deskewed (the token lattice is searched over +-20
  degrees) and digits outside the grid (page numbers, surrounding text) are
  dropped by the lattice fit. A grid filled in by hand is refused, because
  there the recogniser glues whole rows into words and the split is a guess.
  The digits are clustered into nine rows and columns on-device with ML Kit.
  `integration_test/ocr_test.dart` runs the pipeline on photos pushed to
  `/sdcard/Android/data/com.sfalda.sudoku/files/examples/` for tuning.
- Leaderboard: every completed game is recorded with level, errors, hints, the
  playing time and the date and hour it was finished. Abandoned games are not recorded. Time is counted only
  while a game is in progress and the app is in the foreground, so locking the
  tablet or switching app does not inflate it.

Levels map on the QQWing difficulties the same way the web service does:
Easy→simple, Medium→easy, Hard→intermediate, Very Hard→expert, Expert→expert.
QQWing rates a puzzle by the techniques needed to solve it, not by the number of
givens, so an easy puzzle can have as few as ~23 givens.

## Languages

English and Italian, with `flutter_localizations` and ARB files in `lib/l10n/`.
The app follows the system language by default; the translate button in the app
bar overrides it and the choice is saved (`locale` in `shared_preferences`).
A language with no ARB file falls back to English.

To add one, copy `lib/l10n/app_en.arb`, translate it, and add the locale to
`AppLocalizations.supportedLocales` (generated) and to the language dialog in
`lib/main.dart`.

Regenerate the localization classes with `flutter gen-l10n` (also runs on build).

## Icon and splash

Source art: `../icons/Glossy Sudoku Puzzle Icon with Pencil.png`. Generated assets
live in `assets/icon/` and `assets/splash/`; regenerate the platform resources
after changing the art:

```bash
dart run icons_launcher:create          # launcher icons (android, ios, macos, windows, linux)
dart run flutter_native_splash:create   # splash (android incl. Android 12+, ios)
```

## Status

Part of the `sudoku-app` repository: see
[../docs/PROJECT_STATUS.md](../docs/PROJECT_STATUS.md) for what is verified and
what is still missing.

## Notes

- Not built for web: the qqwing package uses `dart:io`.
- Fixed cells cannot be edited (the Angular app lets you overwrite givens).
- Notes are drawn in their classic 3x3 positions instead of flowing in order.
