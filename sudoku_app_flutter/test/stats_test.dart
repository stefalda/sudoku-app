/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'package:flutter/widgets.dart';

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku_app/game.dart';
import 'package:sudoku_app/generator.dart';
import 'package:sudoku_app/leaderboard.dart';
import 'package:sudoku_app/sos.dart';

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

GameController newController({PuzzleGenerator? generator}) => GameController(
  generator: generator ?? generatorFrom(puzzle),
  // No periodic timer in tests: they call tick() themselves.
  autoTick: false,
);

Score score({required int seconds, DateTime? at, String level = 'EASY'}) =>
    Score(
      level: level,
      seconds: seconds,
      errors: 0,
      hints: 0,
      finishedAt: at ?? DateTime(2026, 12, 7, 10),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('clock', () {
    test('counts only while a game is in progress', () async {
      final game = newController();
      await game.newGame(Level.easy);
      expect(game.clockRunning, isTrue);

      game.tick();
      game.tick();
      expect(game.elapsedSeconds, 2);

      game.onLifecycleChanged(AppLifecycleState.paused);
      expect(game.clockRunning, isFalse);
      game.tick();
      expect(game.elapsedSeconds, 2);

      game.onLifecycleChanged(AppLifecycleState.resumed);
      expect(game.clockRunning, isTrue);
      game.tick();
      expect(game.elapsedSeconds, 3);
    });

    test('stops when the puzzle is completed', () async {
      final game = newController(generator: generatorFrom(almostDone));
      await game.newGame(Level.easy);
      game.tick();
      game.place(8, 8, 9);

      expect(game.completed, isTrue);
      expect(game.clockRunning, isFalse);
      game.tick();
      expect(game.elapsedSeconds, 1);
    });
  });

  test('a hint is marked so the cell can animate', () async {
    final game = newController();
    await game.newGame(Level.easy);
    expect(game.hinted, isNull);
    expect(game.hintPulse, 0);

    game.select(0, 0);
    game.hint();

    expect(game.hinted, (row: 0, col: 0));
    expect(game.hintPulse, 1);
    expect(game.grid[0][0].value, 1);
  });

  group('scores', () {
    test('a completed game records level, result and playing time', () async {
      final game = newController(generator: generatorFrom(almostDone));
      await game.newGame(Level.easy);
      game.tick();
      game.tick();
      game.tick();
      game.place(8, 8, 9);

      expect(game.scores, hasLength(1));
      final entry = game.scores.single;
      expect(entry.seconds, 3);
      expect(entry.level, 'EASY');

      await pumpEventQueue();
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString(GameController.scoresKey)!;
      expect(saved, contains('"seconds":3'));
    });

    test('starting a new game does not record anything', () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.tick();
      game.tick();

      await game.newGame(Level.hard);

      expect(game.scores, isEmpty);
      expect(game.elapsedSeconds, 0);
      expect(game.level, Level.hard);
    });

    test('an untouched game is not recorded', () async {
      final game = newController();
      await game.newGame(Level.easy);
      await game.newGame(Level.medium);

      expect(game.scores, isEmpty);
    });

    test('scores survive a restart', () async {
      final game = newController(generator: generatorFrom(almostDone));
      await game.newGame(Level.easy);
      game.tick();
      game.place(8, 8, 9);
      await pumpEventQueue();

      final restored = newController();
      await restored.restore();
      expect(restored.scores, hasLength(1));
      expect(restored.scores.single.seconds, 1);
    });

    test('completed games rank by playing time', () {
      final ranked = rankedScores([
        score(seconds: 120),
        score(seconds: 30),
        score(seconds: 90, level: 'HARD'),
      ]);

      expect(ranked.map((s) => s.seconds), [30, 90, 120]);
    });

    test('legacy abandoned entries are ignored', () async {
      SharedPreferences.setMockInitialValues({
        GameController.scoresKey:
            '[{"level":"EASY","completed":false,"seconds":10,"errors":0,"hints":0,"finishedAt":"2026-12-07T10:00:00.000"},'
            '{"level":"HARD","completed":true,"seconds":50,"errors":1,"hints":0,"finishedAt":"2026-12-07T11:00:00.000"}]',
      });

      final game = newController();
      await game.restore();

      expect(game.scores, hasLength(1));
      expect(game.scores.single.seconds, 50);
    });
  });

  group('save for later', () {
    test('saves the game and leaves nothing in progress', () async {
      final game = newController();
      await game.newGame(Level.hard);
      game.tick();
      game.tick();
      game.place(0, 0, 1);

      await game.saveForLater();

      expect(game.hasSavedGame, isTrue);
      expect(game.hasGame, isFalse);
      expect(game.clockRunning, isFalse);
      expect(game.elapsedSeconds, 0);

      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString(GameController.savedGamesKey), isNotNull);
      final saved = jsonDecode(
        preferences.getString(GameController.stateKey)!,
      ) as Map<String, Object?>;
      expect(((saved['grid'] as List).first as List).first['value'], 0);
    });

    test('resuming brings back grid, level and time', () async {
      final game = newController();
      await game.newGame(Level.hard);
      game.tick();
      game.tick();
      game.place(0, 0, 1);
      await game.saveForLater();

      final fresh = newController();
      await fresh.restore();
      expect(fresh.hasSavedGame, isTrue);
      expect(fresh.hasGame, isFalse);

      await fresh.resumeSaved(fresh.savedGames.single.id);

      expect(fresh.hasSavedGame, isFalse);
      expect(fresh.hasGame, isTrue);
      expect(fresh.level, Level.hard);
      expect(fresh.grid[0][0].value, 1);
      expect(fresh.elapsedSeconds, 2);
      expect(fresh.clockRunning, isTrue);
      final preferences = await SharedPreferences.getInstance();
      expect(
        jsonDecode(preferences.getString(GameController.savedGamesKey)!),
        isEmpty,
      );
    });

    test('several games can be saved and resumed in any order', () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.place(0, 0, 1);
      await game.saveForLater();
      await game.newGame(Level.hard);
      game.place(0, 1, 1);
      await game.saveForLater();

      expect(game.savedGames, hasLength(2));
      expect(game.savedGames.first.level, 'HARD');
      expect(game.savedGames.last.level, 'EASY');

      await game.resumeSaved(game.savedGames.last.id);

      expect(game.savedGames, hasLength(1));
      expect(game.level, Level.easy);
      expect(game.grid[0][0].value, 1);
    });

    test('a saved game can be deleted', () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.place(0, 0, 1);
      await game.saveForLater();

      await game.deleteSaved(game.savedGames.single.id);

      expect(game.savedGames, isEmpty);
      expect(game.hasSavedGame, isFalse);
    });

    test('a completed game cannot be saved for later', () async {
      final game = newController(generator: generatorFrom(almostDone));
      await game.newGame(Level.easy);
      game.place(8, 8, 9);

      expect(game.canSaveForLater, isFalse);
      await game.saveForLater();
      expect(game.hasSavedGame, isFalse);
    });
  });

  group('undo', () {
    test('takes back a digit', () async {
      final game = newController();
      await game.newGame(Level.easy);
      expect(game.canUndo, isFalse);

      game.place(0, 0, 1);
      expect(game.canUndo, isTrue);
      game.undo();

      expect(game.grid[0][0].value, 0);
      expect(game.canUndo, isFalse);
    });

    test('takes back notes', () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.toggleNote(0, 0, 5);
      expect(game.grid[0][0].notes, [5]);

      game.undo();

      expect(game.grid[0][0].notes, isEmpty);
    });

    test('takes back errors and hints counters', () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.place(0, 0, 9); // duplicate: one error
      game.place(0, 0, 1);
      game.select(0, 0);
      game.hint();

      expect(game.errors, 1);
      expect(game.hints, 1);

      game.undo(); // hint
      game.undo(); // valid digit
      game.undo(); // the duplicate

      expect(game.errors, 0);
      expect(game.hints, 0);
      expect(game.grid[0][0].value, 0);
    });

    test('undoing the finishing move removes its score', () async {
      final game = newController(generator: generatorFrom(almostDone));
      await game.newGame(Level.easy);
      game.place(8, 8, 9);
      await pumpEventQueue();
      expect(game.completed, isTrue);
      expect(game.scores, hasLength(1));

      game.undo();

      expect(game.completed, isFalse);
      expect(game.scores, isEmpty);
      expect(game.grid[8][8].value, 0);
    });
  });

  group('sos', () {
    test('openSos highlights the technique and follows the notes', () async {
      final game = newController(generator: generatorFrom(almostDone));
      await game.newGame(Level.easy);
      // One hole left: a naked single on the last cell.
      game.openSos();
      expect(game.sosOpen, isTrue);
      expect(game.sosHint, isA<SosNakedSingle>());
      expect(game.highlighted, isNotEmpty);

      // Crossing out the only right digit in that cell leaves SOS with
      // nothing to suggest (rather than a wrong digit).
      game.toggleNote(8, 8, 2);
      expect(game.sosHint, isNull);
      expect(game.highlighted, isEmpty);

      game.closeSos();
      expect(game.sosOpen, isFalse);
      expect(game.highlighted, isEmpty);
    });

    test('a new game closes the SOS panel', () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.openSos();
      expect(game.sosOpen, isTrue);

      await game.newGame(Level.hard);

      expect(game.sosOpen, isFalse);
      expect(game.highlighted, isEmpty);
    });
  });

  group('check', () {
    test('reports whether the filled cells match the solution', () async {
      final game = newController();
      await game.newGame(Level.easy);
      expect(game.hasGame, isTrue);
      expect(game.matchesSolution, isTrue); // the givens are right

      game.place(0, 2, 2); // valid (no other 2 in the row) but wrong
      expect(game.matchesSolution, isFalse);

      game.place(0, 2, 3); // the solution value
      expect(game.matchesSolution, isTrue);
    });
  });

  group('formatting', () {
    test('durations are minutes and seconds', () {
      expect(formatDuration(0), '00:00');
      expect(formatDuration(75), '01:15');
      expect(formatDuration(3600), '60:00');
    });

    test('dates are day/month/year and times are hour:minute', () {
      expect(formatDate(DateTime(2026, 12, 7)), '07/12/2026');
      expect(formatClock(DateTime(2026, 12, 7, 9, 5)), '09:05');
      expect(formatClock(DateTime(2026, 12, 7, 21, 40)), '21:40');
    });
  });
}
