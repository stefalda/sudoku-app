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
import 'package:sudoku_app/sos.dart';

const String solved =
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

List<int> board(String s) => [for (final c in s.split('')) int.parse(c)];

/// Candidates grid with the given (row, col) -> digits entries.
List<Set<int>> emptyCandidates() => List<Set<int>>.generate(81, (_) => <int>{});

void main() {
  test('candidates ignore the digits of row, column and box', () {
    final values = board(solved);
    expect(candidatesFor(values)[0], isEmpty);
    values[0] = 0;
    expect(candidatesFor(values)[0], {5});
  });

  test('the player notes narrow the candidates', () {
    final values = board(solved)..[40] = 0;
    final notes = List<Set<int>>.generate(81, (_) => <int>{});
    notes[40] = {2, 5};
    expect(candidatesFor(values, notes: notes)[40], {5});
  });

  test('a wrong note does not make SOS place a wrong digit', () {
    final values = board(solved)..[40] = 0;
    final notes = List<Set<int>>.generate(81, (_) => <int>{});
    notes[40] = {2}; // the solution there is 5
    // Without the check the naked single would be 2, which is wrong.
    expect(findHint(values), isA<SosNakedSingle>());
    expect(findHint(values, notes: notes, solution: board(solved)), isNull);
  });

  test('naked single', () {
    final values = board(solved)..[40] = 0;
    final hint = findHint(values);
    expect(hint, isA<SosNakedSingle>());
    expect(hint!.placement, (row: 4, col: 4, value: 5));
    expect(hint.cells, [40]);
  });

  test('hidden single', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    candidates[0] = {1, 2};
    candidates[1] = {2, 3};

    expect(nakedSingleFor(candidates, values), isNull);
    final hint = hiddenSingleFor(candidates, values)! as SosHiddenSingle;
    expect((hint.row, hint.col, hint.value), (0, 0, 1));
    expect(hint.unit, SosUnit.row);
    expect(hint.placement, (row: 0, col: 0, value: 1));
  });

  test('locked candidates: pointing', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // In box 0 the 5 only fits on row 0; it is also a candidate in row 0
    // outside the box.
    candidates[0] = {5};
    candidates[1] = {5};
    candidates[4] = {5}; // row 0, box 1

    final hint =
        lockedCandidatesFor(candidates, values)! as SosLockedCandidates;
    expect(hint.pointing, isTrue);
    expect(hint.value, 5);
    expect(hint.lineUnit, SosUnit.row);
    expect(hint.lineIndex, 0);
    expect(hint.boxIndex, 0);
    expect(hint.eliminations.single.row, 0);
    expect(hint.eliminations.single.col, 4);
  });

  test('locked candidates: claiming', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // In column 0 the 7 only fits inside box 0, and is a candidate elsewhere
    // in box 0.
    candidates[0] = {7};
    candidates[9] = {7};
    candidates[20] = {7}; // box 0, row 2: it does not share a row with the
    // two sevens of column 0, so only the column claiming applies

    final hint =
        lockedCandidatesFor(candidates, values)! as SosLockedCandidates;
    expect(hint.pointing, isFalse);
    expect(hint.lineUnit, SosUnit.column);
    expect(hint.lineIndex, 0);
    expect(hint.boxIndex, 0);
    expect(hint.eliminations.single.row, 2);
  });

  test('naked pair removes the two digits from the unit', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    candidates[0] = {3, 7};
    candidates[1] = {3, 7};
    candidates[2] = {3, 7, 9};

    final hint = subsetFor(candidates, values)! as SosSubset;
    expect(hint.technique, SosTechnique.nakedPair);
    expect(hint.values, [3, 7]);
    expect(hint.pattern, [0, 1]);
    expect(hint.eliminations, contains(const SosElimination(0, 2, 3)));
    expect(hint.eliminations, contains(const SosElimination(0, 2, 7)));
  });

  test('hidden pair removes the other candidates from the two cells', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    candidates[0] = {3, 7, 9};
    candidates[1] = {3, 7};
    // 3 and 7 can only be in cells 0 and 1 of the row.

    final hint = subsetFor(candidates, values)! as SosSubset;
    expect(hint.technique, SosTechnique.hiddenPair);
    expect(hint.values, [3, 7]);
    expect(hint.eliminations, [const SosElimination(0, 0, 9)]);
  });

  test('naked triple', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Three cells with the same three candidates: no pair inside them.
    candidates[0] = {1, 2, 3};
    candidates[1] = {1, 2, 3};
    candidates[2] = {1, 2, 3};
    candidates[3] = {1, 2, 3, 4};

    final hint = subsetFor(candidates, values)! as SosSubset;
    expect(hint.technique, SosTechnique.nakedTriple);
    expect(hint.values, [1, 2, 3]);
    expect(hint.eliminations, contains(const SosElimination(0, 3, 1)));
  });

  test('X-Wing', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    for (final (row, col) in [(0, 2), (0, 6), (4, 2), (4, 6), (2, 2), (6, 6)]) {
      candidates[row * 9 + col] = {5};
    }

    final hint = xWingFor(candidates, values)!;
    expect(hint.value, 5);
    expect(hint.byRows, isTrue);
    expect((hint.first, hint.second), (0, 4));
    expect(hint.cells, containsAll([2, 6, 38, 42]));
    expect(
      hint.eliminations.map((e) => (e.row, e.col)),
      containsAll([(2, 2), (6, 6)]),
    );
  });

  test('XY-Wing', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Pivot at R1C1 = {1,2}; pincers {2,3} in the same row and {1,3} in the
    // same box; the digit 3 goes away from a cell that sees both pincers.
    candidates[0] = {1, 2};
    candidates[4] = {2, 3}; // row 0
    candidates[10] = {1, 3}; // box 0 (row 1, col 1)
    candidates[13] = {1, 2, 3}; // row 1, sees 4 and 10

    final hint = xyWingFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.pivot, 0);
    expect(hint.removed, 3);
    expect(hint.eliminations.map((e) => (e.row, e.col)), contains((1, 4)));
  });

  test('Swordfish', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // The 6 fits in three rows on the same three columns, and is a candidate
    // elsewhere in those columns.
    for (final (row, cols) in [
      (0, [1, 2]),
      (3, [1, 2, 3]),
      (6, [2, 3]),
      (8, [1]),
    ]) {
      for (final col in cols) {
        candidates[row * 9 + col] = {6};
      }
    }

    final hint = swordfishFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.value, 6);
    expect(hint.lines, [0, 3, 6]);
    expect(hint.eliminations.map((e) => (e.row, e.col)), contains((8, 1)));
  });

  test('the hidden subset action says which candidates to remove', () {
    // The example from the player: three cells, the digits 1, 8 and 9 are
    // confined to them, so the extra 2 and 4 of the third cell must go.
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Three cells in different boxes, so the row is the only unit involved.
    candidates[0] = {8, 9};
    candidates[3] = {1, 8, 9};
    candidates[6] = {1, 2, 4, 9};

    final hint = subsetFor(candidates, values)! as SosSubset;
    expect(hint.technique, SosTechnique.hiddenTriple);
    expect(hint.values, [1, 8, 9]);
    expect(
      hint.eliminations.map((e) => (e.col, e.value)),
      containsAll([(6, 2), (6, 4)]),
    );
  });

  test('Skyscraper removes the digit from the cells seeing both tops', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Digit 4: rows 0 and 1 have two positions each and share column 1; the
    // two tops are both in box 1, so a candidate there sees both.
    for (final (row, col) in [(0, 1), (0, 3), (1, 1), (1, 5), (2, 4)]) {
      candidates[row * 9 + col] = {4};
    }

    final hint = skyscraperFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.value, 4);
    expect(hint.byRows, isTrue);
    expect(hint.eliminations.map((e) => (e.row, e.col)), contains((2, 4)));
  });

  test('Empty rectangle', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // In box 0 the 8 sits on row 1 and column 2 (an L); row 1 and column 2
    // have conjugate pairs reaching outside the box.
    candidates[9 + 2] = {8}; // row 1, col 2 (the L)
    candidates[2 * 9 + 1] = {8}; // row 2, col 1 (the L)
    candidates[9 + 5] = {8}; // row 1, col 5: the pair of row 1
    candidates[6 * 9 + 2] = {8}; // row 6, col 2: the pair of column 2
    candidates[6 * 9 + 5] = {8}; // row 6, col 5: the cell to clear

    final hint = emptyRectangleFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.value, 8);
    expect(hint.boxIndex, 0);
    expect((hint.row, hint.col), (1, 2));
    expect(hint.eliminations.single.row, 6);
    expect(hint.eliminations.single.col, 5);
    expect(hint.eliminations.single.value, 8);
  });

  test('W-Wing', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Two {3,7} cells that do not see each other, linked by the pair of 3 in
    // column 1: R1C1 and R9C1.
    candidates[0] = {3, 7}; // R1C1
    candidates[80] = {3, 7}; // R9C9
    candidates[72] = {3, 9}; // R9C1, the other end of the pair on 3
    candidates[8] = {7}; // R1C9: sees both {3,7} cells, so its 7 can go

    final hint = wWingFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.digits, [3, 7]);
    expect(hint.removed, 7);
    expect(hint.eliminations.map((e) => (e.row, e.col)), contains((0, 8)));
  });

  test('Simple coloring removes the impossible colour', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Chain on 2: R1C1 - R5C1 (column 1) - R5C5 (row 5) - R1C5 (column 5).
    // R1C9 sees both colours in row 1, so its 2 can go.
    for (final index in [0, 36, 40, 4, 8]) {
      candidates[index] = {2};
    }

    final hint = coloringFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.value, 2);
    expect(hint.chain, containsAll([0, 36, 40, 4]));
    expect(hint.eliminations.map((e) => (e.row, e.col)), contains((0, 8)));
  });

  test('Unique rectangle removes the pair from the fourth corner', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Rectangle R1C1, R1C4, R4C1, R4C4 across two boxes; three corners are
    // {1,6}, the fourth has an extra candidate.
    // Rectangle R1C1, R1C4, R2C1, R2C4: same band, two stacks.
    for (final index in [0, 3, 9]) {
      candidates[index] = {1, 6};
    }
    candidates[12] = {1, 6, 9};

    final hint = uniqueRectangleFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.digits, [1, 6]);
    expect(hint.target, 12);
    expect(hint.eliminations, contains(const SosElimination(1, 3, 1)));
    expect(hint.eliminations, contains(const SosElimination(1, 3, 6)));
  });

  test('XY-Chain links two bivalue cells', () {
    final values = List<int>.filled(81, 0);
    final candidates = emptyCandidates();
    // Start {1,2} at R1C1, middle {2,3} at R1C5, end {3,1} at R5C5, and a cell
    // that sees both ends.
    candidates[0] = {1, 2};
    candidates[4] = {2, 3};
    candidates[40] = {1, 3};
    candidates[36] = {1, 2, 3}; // R5C1 sees R1C1 and R5C5

    final hint = xyChainFor(candidates, values);
    expect(hint, isNotNull);
    expect(hint!.value, 1);
    expect(hint.chain.length, greaterThanOrEqualTo(2));
    expect(hint.eliminations.map((e) => (e.row, e.col)), contains((4, 0)));
  });
}
