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
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku_app/game.dart';
import 'package:sudoku_app/generator.dart';
import 'package:sudoku_app/leaderboard.dart';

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

Score score({
  required int seconds,
  bool completed = true,
  DateTime? at,
  String level = 'EASY',
}) => Score(
  level: level,
  completed: completed,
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
      expect(entry.completed, isTrue);
      expect(entry.seconds, 3);
      expect(entry.level, 'EASY');

      await pumpEventQueue();
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString(GameController.scoresKey)!;
      expect(saved, contains('"seconds":3'));
      expect(saved, contains('"completed":true'));
    });

    test('starting a new game records the abandoned one', () async {
      final game = newController();
      await game.newGame(Level.easy);
      game.tick();
      game.tick();

      await game.newGame(Level.hard);

      expect(game.scores, hasLength(1));
      expect(game.scores.single.completed, isFalse);
      expect(game.scores.single.seconds, 2);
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
      expect(restored.scores.single.completed, isTrue);
    });

    test('completed games rank by time, then abandoned by date', () {
      final ranked = rankedScores([
        score(seconds: 120),
        score(seconds: 30),
        score(seconds: 90, completed: false, at: DateTime(2026, 1, 1)),
        score(seconds: 45, completed: false, at: DateTime(2026, 6, 1)),
      ]);

      expect(ranked.map((s) => s.seconds), [30, 120, 45, 90]);
      expect(ranked.map((s) => s.completed), [true, true, false, false]);
    });
  });

  group('formatting', () {
    test('durations are minutes and seconds', () {
      expect(formatDuration(0), '00:00');
      expect(formatDuration(75), '01:15');
      expect(formatDuration(3600), '60:00');
    });

    test('dates are day/month/year', () {
      expect(formatDate(DateTime(2026, 12, 7)), '07/12/2026');
    });
  });
}
