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
const String almostDone =
    '19324568778296143546578392127463915865841279393157824654789631232915786481632457.';

List<int> digits(String board) => [
  for (final c in board.split('')) c == '.' ? 0 : int.parse(c),
];

PuzzleGenerator generatorFrom(String puzzleBoard) =>
    (level) async => (puzzle: digits(puzzleBoard), solution: digits(solution));

/// Creates a controller with a running game already saved, so the level
/// chooser stays closed on start.
Future<GameController> savedGame({PuzzleGenerator? generator}) async {
  final game = GameController(generator: generator ?? generatorFrom(puzzle));
  await game.newGame(Level.easy);
  return game;
}

Future<GameController> pumpApp(
  WidgetTester tester, {
  PuzzleGenerator? generator,
}) async {
  SharedPreferences.setMockInitialValues({});
  // Tall window so the whole board and the keypad are on screen.
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final game = await savedGame(generator: generator);
  await tester.pumpWidget(SudokuApp(controller: game));
  await tester.pumpAndSettle();
  return game;
}

void main() {
  testWidgets('asks for a level when no game is saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      SudokuApp(controller: GameController(generator: generatorFrom(puzzle))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a level'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('level-EASY')));
    await tester.pumpAndSettle();

    expect(find.text('Difficulty: Easy'), findsOneWidget);
  });

  testWidgets('dismissing the level chooser shows the new game prompt', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      SudokuApp(controller: GameController(generator: generatorFrom(puzzle))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a level'), findsNothing);
    expect(find.byKey(const ValueKey('new-game-empty')), findsOneWidget);
  });

  testWidgets('the keypad stays on screen in a short window', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = await savedGame();
    await tester.pumpWidget(SudokuApp(controller: game));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a cell and a number fills the cell', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a wrong value is counted as an error', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-9')));
    await tester.pump();

    expect(find.text('Errors: 1'), findsOneWidget);
  });

  testWidgets('notes mode writes annotations', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('notes')));
    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('delete clears the selected cell', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('erase')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsNothing,
    );
  });

  testWidgets('hint fills the cell and counts', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('hint')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(find.text('Hints: 1'), findsOneWidget);
  });

  testWidgets('reset restores the original puzzle', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.replay));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsNothing,
    );
  });

  testWidgets('new game asks for a level and shows it', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('new-game')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a level'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('level-EXPERT')));
    await tester.pumpAndSettle();

    expect(find.text('Difficulty: Expert'), findsOneWidget);
  });

  testWidgets('theme toggle switches to dark and is saved', (tester) async {
    await pumpApp(tester);

    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('theme')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.light_mode), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('theme'), 'dark');
  });

  testWidgets('completing the puzzle shows the congratulations dialog', (
    tester,
  ) async {
    await pumpApp(tester, generator: generatorFrom(almostDone));

    await tester.tap(find.byKey(const ValueKey('cell-8-8')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-9')));
    await tester.pumpAndSettle();

    expect(find.text('Congratulations!'), findsOneWidget);
  });
}
