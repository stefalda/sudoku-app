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
import 'package:sudoku_app/main.dart';

const String puzzle =
    '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9';
const String solution =
    '193245687782961435465783921274639158658412793931578246547896312329157864816324579';

List<int> digits(String board) => [
  for (final c in board.split('')) c == '.' ? 0 : int.parse(c),
];

PuzzleGenerator generatorFrom(String puzzleBoard) =>
    (level) async => (puzzle: digits(puzzleBoard), solution: digits(solution));

/// A controller with a running, already saved game: no level dialog on start.
Future<GameController> savedGame() async {
  final game = GameController(
    generator: generatorFrom(puzzle),
    autoTick: false,
  );
  await game.newGame(Level.easy);
  return game;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('locale controller restores and persists the choice', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = LocaleController();
    await controller.restore();
    expect(controller.value, isNull);

    await controller.select(const Locale('it'));
    expect(controller.value, const Locale('it'));

    final restored = LocaleController();
    await restored.restore();
    expect(restored.value, const Locale('it'));

    await restored.select(null);
    expect(restored.value, isNull);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(LocaleController.localeKey), 'system');
  });

  testWidgets('follows the system language by default', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.platformDispatcher.localesTestValue = const [Locale('it', 'IT')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(
      SudokuApp(
        controller: GameController(
          generator: generatorFrom(puzzle),
          autoTick: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scegli un livello'), findsOneWidget);
    expect(find.text('Annulla'), findsOneWidget);
  });

  testWidgets('a saved language is used on start', (tester) async {
    SharedPreferences.setMockInitialValues({LocaleController.localeKey: 'it'});

    await tester.pumpWidget(
      SudokuApp(
        controller: GameController(
          generator: generatorFrom(puzzle),
          autoTick: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scegli un livello'), findsOneWidget);
  });

  testWidgets('switching the language updates the UI and is saved', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SudokuApp(controller: await savedGame()));
    await tester.pumpAndSettle();
    expect(find.text('Difficulty: Easy'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language')));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Italiano'), findsOneWidget);

    await tester.tap(find.text('Italiano'));
    await tester.pumpAndSettle();

    expect(find.text('Difficoltà: Facile'), findsOneWidget);
    expect(find.text('Suggerimenti: 0'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(LocaleController.localeKey), 'it');
  });

  testWidgets('switching back to the system language', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final localeController = LocaleController();
    await localeController.select(const Locale('it'));
    await tester.pumpWidget(
      SudokuApp(
        controller: await savedGame(),
        localeController: localeController,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Difficoltà: Facile'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-system')));
    await tester.pumpAndSettle();

    // The test platform locale is en-US, so the UI falls back to English.
    expect(find.text('Difficulty: Easy'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(LocaleController.localeKey), 'system');
  });
}
