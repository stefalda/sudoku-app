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

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku_app/game.dart';
import 'package:sudoku_app/generator.dart';

const String puzzle =
    '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9';
const String solution =
    '193245687782961435465783921274639158658412793931578246547896312329157864816324579';

List<int> digits(String board) => [
  for (final c in board.split('')) c == '.' ? 0 : int.parse(c),
];

Future<Puzzle> fakeGenerator(Level level) async =>
    (puzzle: digits(puzzle), solution: digits(solution));

/// Same puzzle but with only the last cell empty, to test completion.
const String almostDone =
    '19324568778296143546578392127463915865841279393157824654789631232915786481632457.';

Future<Puzzle> almostDoneGenerator(Level level) async =>
    (puzzle: digits(almostDone), solution: digits(solution));

GameController newController({PuzzleGenerator generator = fakeGenerator}) =>
    GameController(generator: generator);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('restore without saved state asks for a level', () async {
    var generated = false;
    final game = GameController(
      generator: (level) async {
        generated = true;
        return (puzzle: digits(puzzle), solution: digits(solution));
      },
    );

    await game.restore();

    expect(game.needsLevel, isTrue);
    expect(game.hasGame, isFalse);
    expect(game.loading, isFalse);
    expect(generated, isFalse);
  });

  test('restore of a completed puzzle asks for a level', () async {
    final finished = newController(generator: almostDoneGenerator);
    await finished.newGame(Level.easy);
    finished.place(8, 8, 9);
    expect(finished.completed, isTrue);
    await pumpEventQueue();

    final restored = newController();
    await restored.restore();

    expect(restored.needsLevel, isTrue);
  });

  test('starting a game clears the level prompt', () async {
    final game = newController();
    await game.restore();
    expect(game.needsLevel, isTrue);

    await game.newGame(Level.medium);

    expect(game.needsLevel, isFalse);
    expect(game.hasGame, isTrue);
  });

  test('dismissing the level prompt is remembered', () async {
    final game = newController();
    await game.restore();
    game.skipLevelPrompt();

    expect(game.needsLevel, isFalse);
    expect(game.hasGame, isFalse);
  });

  test('restore brings back a saved game', () async {
    final game = newController();
    await game.newGame(Level.hard);
    game.place(0, 0, 1);
    await pumpEventQueue();

    final restored = newController();
    await restored.restore();
    expect(restored.level, Level.hard);
    expect(restored.grid[0][0].value, 1);
    expect(restored.grid[0][1].value, 9);
  });

  test('valid value is accepted and saved', () async {
    final game = newController();
    await game.newGame(Level.easy);
    game.place(0, 0, 1);

    expect(game.grid[0][0].value, 1);
    expect(game.grid[0][0].invalid, isFalse);
    expect(game.errors, 0);

    await pumpEventQueue();
    final preferences = await SharedPreferences.getInstance();
    final saved = jsonDecode(
      preferences.getString(GameController.stateKey)!,
    ) as Map<String, Object?>;
    expect(((saved['grid'] as List).first as List).first['value'], 1);
  });

  test('duplicate value is flagged and counted as an error', () async {
    final game = newController();
    await game.newGame(Level.easy);
    game.place(0, 0, 9); // 9 is already in the first row

    expect(game.grid[0][0].invalid, isTrue);
    expect(game.errors, 1);
  });

  test('notes are toggled and sorted', () async {
    final game = newController();
    await game.newGame(Level.easy);
    game.toggleNotes();
    game.place(0, 0, 7);
    game.place(0, 0, 3);

    expect(game.grid[0][0].value, 0);
    expect(game.grid[0][0].notes, [3, 7]);

    game.place(0, 0, 3);
    expect(game.grid[0][0].notes, [7]);
  });

  test(
    'placing a value removes that note from row, column and square',
    () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.toggleNotes();
      game.place(0, 0, 5);
      game.place(1, 1, 5);
      game.toggleNotes();

      game.place(0, 5, 5); // solution value for row 1, column 6

      expect(game.grid[0][5].value, 5);
      expect(game.grid[0][0].notes, isEmpty);
      // (1,1) shares neither row, column nor square with (0,5).
      expect(game.grid[1][1].notes, [5]);
    },
  );

  test('hint fills the selected cell with the solution value', () async {
    final game = newController();
    await game.newGame(Level.easy);
    game.select(0, 0);
    game.hint();

    expect(game.grid[0][0].value, 1);
    expect(game.hints, 1);
  });

  test('fixed cells and hints on fixed cells are ignored', () async {
    final game = newController();
    await game.newGame(Level.easy);

    game.place(0, 1, 5);
    expect(game.grid[0][1].value, 9);

    game.select(0, 1);
    game.hint();
    expect(game.grid[0][1].value, 9);
    expect(game.hints, 0);
  });

  test('a value placed nine times is reported as completed', () async {
    final game = newController();
    await game.newGame(Level.easy);
    game.grid = boardFromDigits([...List.filled(9, 5), ...List.filled(72, 0)]);

    expect(game.isValueCompleted(5), isTrue);
    expect(game.isValueCompleted(1), isFalse);
  });

  test('filling the last cell completes the game once', () async {
    final game = newController(generator: almostDoneGenerator);
    await game.newGame(Level.easy);
    game.place(8, 8, 9);

    expect(game.completed, isTrue);
    expect(game.completedCount, 1);

    game.place(8, 8, 9);
    expect(game.completedCount, 1);
  });

  test('reset restores the original grid and clears the counters', () async {
    final game = newController();
    await game.newGame(Level.easy);
    game.place(0, 0, 9);
    game.select(0, 0);
    game.hint();

    game.reset();

    expect(game.grid[0][0].value, 0);
    expect(game.grid[0][1].value, 9);
    expect(game.errors, 0);
    expect(game.hints, 0);
    expect(game.selected, isNull);
  });

  test('new game uses the requested level', () async {
    Level? requested;
    final game = GameController(
      generator: (level) async {
        requested = level;
        return (puzzle: digits(puzzle), solution: digits(solution));
      },
    );

    await game.newGame(Level.veryHard);

    expect(requested, Level.veryHard);
    expect(game.level, Level.veryHard);
  });

  test('level ids round trip and unknown ids fall back to easy', () {
    expect(Level.fromId('VERY_HARD'), Level.veryHard);
    expect(Level.fromId('nope'), Level.easy);
    expect(Level.fromId(null), Level.easy);
  });
}
