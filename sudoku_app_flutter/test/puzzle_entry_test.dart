/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qqwing/qqwing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku_app/game.dart';
import 'package:sudoku_app/generator.dart';
import 'package:sudoku_app/l10n/app_localizations.dart';
import 'package:sudoku_app/puzzle_entry.dart';

const String puzzle =
    '530070000600195000098000060800060003400803001700020006060000280000419000000080079';
const String solution =
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

List<int> digits(String board) => [
  for (final c in board.split('')) c == '.' ? 0 : int.parse(c),
];

Future<PuzzleCheck> checkOk(List<int> p) async => (
  solvable: true,
  unique: true,
  solution: digits(solution),
  difficulty: Difficulty.intermediate,
);
Future<PuzzleCheck> checkUnsolvable(List<int> p) async =>
    (solvable: false, unique: false, solution: <int>[], difficulty: null);

/// 1x1 transparent PNG, so Image.memory has something valid to decode.
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

Future<void> pumpEntry(
  WidgetTester tester,
  GameController game, {
  PuzzleChecker checker = checkOk,
  Future<XFile?> Function(ImageSource source)? photoPicker,
  PuzzleReader? reader,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: PuzzleEntryScreen(
        game: game,
        checker: checker,
        photoPicker: photoPicker ?? (source) async => null,
        reader: reader,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('checkPuzzleSync', () {
    test('accepts a real puzzle with a unique solution', () {
      final result = checkPuzzleSync([
        for (final c in puzzle.split('')) int.parse(c),
      ]);
      expect(result.solvable, isTrue);
      expect(result.unique, isTrue);
      expect(result.solution.join(), solution);
    });

    test('reports conflicting givens as unsolvable', () {
      final result = checkPuzzleSync([5, 5, ...List.filled(79, 0)]);
      expect(result.solvable, isFalse);
      expect(result.unique, isFalse);
    });

    test('reports puzzles with many solutions', () {
      final result = checkPuzzleSync([5, ...List.filled(80, 0)]);
      expect(result.solvable, isTrue);
      expect(result.unique, isFalse);
    });
  });

  group('parsePuzzleText', () {
    test('keeps digits and blanks, ignores the rest', () {
      expect(parsePuzzleText('5.3 0 7'), [5, 0, 3, 0, 7]);
      expect(parsePuzzleText('12a3'), [1, 2, 3]);
    });
  });

  testWidgets('typing a puzzle and playing it uses the detected level', (
    tester,
  ) async {
    final game = GameController(
      generator: (level) async =>
          (puzzle: digits(puzzle), solution: digits(solution)),
      autoTick: false,
    );
    await game.restore();
    await pumpEntry(tester, game);

    await tester.tap(find.byKey(const ValueKey('puzzle-cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-3')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('play')));
    await tester.pumpAndSettle();

    expect(game.hasGame, isTrue);
    // The checker reported "intermediate", which maps to Hard.
    expect(game.level, Level.hard);
    expect(game.grid[0][0].value, 5);
    expect(game.grid[0][0].fixed, isTrue);
    expect(game.solution[8][8].value, 9);
  });

  testWidgets('the level can be picked by hand', (tester) async {
    final game = GameController(autoTick: false);
    await pumpEntry(tester, game);

    await tester.tap(find.byKey(const ValueKey('level-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expert').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('puzzle-cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('play')));
    await tester.pumpAndSettle();

    expect(game.level, Level.expert);
  });

  testWidgets('an empty grid is rejected', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = GameController(autoTick: false);
    await pumpEntry(tester, game);

    await tester.tap(find.byKey(const ValueKey('play')));
    await tester.pumpAndSettle();

    expect(find.text('Enter at least one digit'), findsOneWidget);
    expect(game.hasGame, isFalse);
  });

  testWidgets('an unsolvable puzzle is reported', (tester) async {
    final game = GameController(autoTick: false);
    await pumpEntry(tester, game, checker: checkUnsolvable);

    await tester.tap(find.byKey(const ValueKey('puzzle-cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('play')));
    await tester.pumpAndSettle();

    expect(find.text('This puzzle has no solution'), findsOneWidget);
    expect(game.hasGame, isFalse);
  });

  testWidgets('a photo is read and pre-fills the grid', (tester) async {
    final game = GameController(autoTick: false);
    await pumpEntry(
      tester,
      game,
      photoPicker: (source) async =>
          XFile.fromData(tinyPng, name: 'sudoku.png'),
      reader: (path) async =>
          (grid: [for (final c in puzzle.split('')) int.parse(c)], digits: 30),
    );

    await tester.tap(find.byKey(const ValueKey('photo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();

    expect(
      find.text('Check the recognised digits against the photo'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('puzzle-cell-0-0')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('puzzle-cell-0-1')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the photo shows under the grid and can be moved', (
    tester,
  ) async {
    final game = GameController(autoTick: false);
    await pumpEntry(
      tester,
      game,
      photoPicker: (source) async =>
          XFile.fromData(tinyPng, name: 'sudoku.png'),
      reader: (path) async =>
          (grid: [for (final c in puzzle.split('')) int.parse(c)], digits: 30),
    );

    await tester.tap(find.byKey(const ValueKey('photo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();

    double opacity() => tester
        .widget<Opacity>(find.byKey(const ValueKey('photo-overlay')))
        .opacity;
    expect(opacity(), closeTo(0.55, 0.001));
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('photo-opacity')));
    await tester.pump();
    expect(opacity(), closeTo(0.8, 0.001));

    // Moving the photo takes the taps away from the cells.
    await tester.tap(find.byKey(const ValueKey('move-photo')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('puzzle-cell-4-4')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-7')));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('puzzle-cell-4-4')),
        matching: find.text('7'),
      ),
      findsNothing,
    );
  });

  testWidgets('an unreadable photo keeps the grid empty', (tester) async {
    final game = GameController(autoTick: false);
    await pumpEntry(
      tester,
      game,
      photoPicker: (source) async =>
          XFile.fromData(tinyPng, name: 'blurry.png'),
      reader: (path) async => (grid: null, digits: 6),
    );

    await tester.tap(find.byKey(const ValueKey('photo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Could not read the grid (6 digits found): frame a single grid, '
        'straight on, or type it in',
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('puzzle-cell-0-0')),
        matching: find.text('5'),
      ),
      findsNothing,
    );
  });

  testWidgets('the erase button clears the selected cell', (tester) async {
    final game = GameController(autoTick: false);
    await pumpEntry(tester, game);

    await tester.tap(find.byKey(const ValueKey('puzzle-cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('puzzle-cell-0-0')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('puzzle-cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('clear')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('puzzle-cell-0-0')),
        matching: find.text('5'),
      ),
      findsNothing,
    );
  });
}
