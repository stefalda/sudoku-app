/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

Future<PuzzleCheck> checkOk(List<int> p) async =>
    (solvable: true, unique: true, solution: digits(solution));
Future<PuzzleCheck> checkUnsolvable(List<int> p) async =>
    (solvable: false, unique: false, solution: <int>[]);

Future<void> pumpEntry(
  WidgetTester tester,
  GameController game, {
  PuzzleChecker checker = checkOk,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: PuzzleEntryScreen(game: game, checker: checker),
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

  testWidgets('typing a puzzle and playing it starts a custom game', (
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
    expect(game.level, Level.custom);
    expect(game.grid[0][0].value, 5);
    expect(game.grid[0][0].fixed, isTrue);
    expect(game.solution[8][8].value, 9);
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
