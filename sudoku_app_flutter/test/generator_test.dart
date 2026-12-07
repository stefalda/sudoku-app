/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:qqwing/qqwing.dart';
import 'package:sudoku_app/generator.dart';

void main() {
  test('every level produces a unique puzzle of that difficulty', () {
    for (final level in Level.values.where((l) => l != Level.custom)) {
      final puzzle = generatePuzzleSync(level);

      final qqwing = QQWing()
        ..setRecordHistory(true)
        ..setPuzzle(puzzle.puzzle);
      expect(qqwing.solve(), isTrue, reason: '${level.id} is not solvable');
      expect(qqwing.getSolution(), puzzle.solution);
      expect(qqwing.getDifficulty(), level.difficulty, reason: level.id);
      expect(qqwing.countSolutionsLimited(), 1, reason: level.id);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('puzzles can be generated from a background isolate', () async {
    final puzzle = await generatePuzzle(Level.easy);
    expect(puzzle.puzzle.length, 81);
    expect(puzzle.solution.length, 81);
    expect(puzzle.puzzle.where((value) => value == 0).length, greaterThan(0));
  });
}
