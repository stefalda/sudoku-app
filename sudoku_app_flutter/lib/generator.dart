/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'dart:isolate';

import 'package:qqwing/qqwing.dart';

/// A game level. The five Angular levels are kept for parity, mapped on the
/// qqwing difficulties the same way the existing web service maps them.
enum Level {
  easy('EASY', Difficulty.simple),
  medium('MEDIUM', Difficulty.easy),
  hard('HARD', Difficulty.intermediate),
  veryHard('VERY_HARD', Difficulty.expert),
  expert('EXPERT', Difficulty.expert),

  /// A puzzle typed in by the player, not generated.
  custom('CUSTOM', Difficulty.unknown);

  const Level(this.id, this.difficulty);

  final String id;
  final Difficulty difficulty;

  static Level fromId(String? id) =>
      Level.values.firstWhere((level) => level.id == id, orElse: () => easy);
}

/// Puzzle and its unique solution, both as 81 digits (0 = empty).
typedef Puzzle = ({List<int> puzzle, List<int> solution});

typedef PuzzleGenerator = Future<Puzzle> Function(Level level);

/// Result of checking a puzzle typed in by the player.
typedef PuzzleCheck = ({
  bool solvable,
  bool unique,
  List<int> solution,
  Difficulty? difficulty,
});

typedef PuzzleChecker = Future<PuzzleCheck> Function(List<int> puzzle);

Future<PuzzleCheck> checkPuzzle(List<int> puzzle) =>
    Isolate.run(() => checkPuzzleSync(puzzle));

PuzzleCheck checkPuzzleSync(List<int> puzzle) {
  final qqwing = QQWing()..setRecordHistory(true);
  if (!qqwing.setPuzzle(puzzle) || !qqwing.solve()) {
    return (
      solvable: false,
      unique: false,
      solution: const <int>[],
      difficulty: null,
    );
  }
  final solution = qqwing.getSolution();
  // Read the rating before counting solutions, which resets the history.
  final difficulty = qqwing.getDifficulty();
  final unique = qqwing.countSolutionsLimited() == 1;
  return (
    solvable: true,
    unique: unique,
    solution: solution,
    difficulty: difficulty,
  );
}

/// The UI level that matches a qqwing rating (Very Hard and Expert both map to
/// expert there, so imported expert puzzles are labelled Expert).
Level? levelFor(Difficulty? difficulty) => switch (difficulty) {
  Difficulty.simple => Level.easy,
  Difficulty.easy => Level.medium,
  Difficulty.intermediate => Level.hard,
  Difficulty.expert => Level.expert,
  _ => null,
};

/// Generates a puzzle of the requested difficulty off the UI isolate.
Future<Puzzle> generatePuzzle(Level level) =>
    Isolate.run(() => generatePuzzleSync(level));

/// Synchronous version, also used by tests and by the isolate.
Puzzle generatePuzzleSync(Level level) {
  final qqwing = QQWing()..setRecordHistory(true);
  // Expert puzzles can take several attempts to hit the difficulty.
  for (int attempt = 0; attempt < 500; attempt++) {
    qqwing.generatePuzzle();
    qqwing.solve();
    if (qqwing.getDifficulty() == level.difficulty) break;
  }
  return (puzzle: qqwing.getPuzzle(), solution: qqwing.getSolution());
}
