/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

part of 'sos.dart';

// ---------------------------------------------------------------------------
// Hints that only remove candidates, each with the pattern that justifies it.
// ---------------------------------------------------------------------------

/// Skyscraper: two lines where the digit has two positions, sharing one of
/// them; the two free ends cannot both be false, so the digit goes away from
/// the cells that see both.
class SosSkyscraper extends SosHint {
  const SosSkyscraper({
    required this.value,
    required this.first,
    required this.second,
    required this.pattern,
    required this.eliminations,
    required this.byRows,
  });

  final int value;
  final int first;
  final int second;
  final List<int> pattern;

  @override
  final List<SosElimination> eliminations;

  final bool byRows;

  @override
  SosTechnique get technique => SosTechnique.skyscraper;
  @override
  List<int> get cells => pattern;
}

/// Empty rectangle: the candidates of a digit inside a box form an L, and two
/// conjugate pairs on its row and column cross outside the box.
class SosEmptyRectangle extends SosHint {
  const SosEmptyRectangle({
    required this.value,
    required this.boxIndex,
    required this.row,
    required this.col,
    required this.pattern,
    required this.eliminations,
  });

  final int value;
  final int boxIndex;

  /// The row and column of the L inside the box.
  final int row;
  final int col;
  final List<int> pattern;

  @override
  final List<SosElimination> eliminations;

  @override
  SosTechnique get technique => SosTechnique.emptyRectangle;
  @override
  List<int> get cells => pattern;
}

/// W-Wing: two identical bivalue cells joined by a conjugate pair of one of
/// their digits; the other digit goes away from the cells that see both.
class SosWWing extends SosHint {
  const SosWWing({
    required this.first,
    required this.second,
    required this.link,
    required this.digits,
    required this.removed,
    required this.eliminations,
  });

  final int first;
  final int second;
  final List<int> link;
  final List<int> digits;
  final int removed;

  @override
  final List<SosElimination> eliminations;

  @override
  SosTechnique get technique => SosTechnique.wWing;
  @override
  List<int> get cells => [first, second, ...link];
}

/// Simple coloring: a chain of conjugate pairs, alternately coloured. A colour
/// that repeats in a unit is impossible, and so is a cell that sees both.
class SosColoring extends SosHint {
  const SosColoring({
    required this.value,
    required this.chain,
    required this.falseCells,
    required this.eliminations,
  });

  final int value;
  final List<int> chain;

  /// The cells of the colour that cannot be true.
  final List<int> falseCells;

  @override
  final List<SosElimination> eliminations;

  @override
  SosTechnique get technique => SosTechnique.simpleColoring;
  @override
  List<int> get cells => chain;
}

/// Unique rectangle: three corners of a rectangle are the same pair, so the
/// fourth cannot hold that pair too or the puzzle would have two solutions.
class SosUniqueRectangle extends SosHint {
  const SosUniqueRectangle({
    required this.digits,
    required this.rectangle,
    required this.target,
    required this.eliminations,
  });

  final List<int> digits;
  final List<int> rectangle;
  final int target;

  @override
  final List<SosElimination> eliminations;

  @override
  SosTechnique get technique => SosTechnique.uniqueRectangle;
  @override
  List<int> get cells => rectangle;
}

/// XY-Chain: a chain of bivalue cells whose ends share a digit, which goes away
/// from the cells that see both ends.
class SosXYChain extends SosHint {
  const SosXYChain({
    required this.value,
    required this.chain,
    required this.eliminations,
  });

  final int value;
  final List<int> chain;

  @override
  final List<SosElimination> eliminations;

  @override
  SosTechnique get technique => SosTechnique.xyChain;
  @override
  List<int> get cells => chain;
}

// ---------------------------------------------------------------------------
// Detectors
// ---------------------------------------------------------------------------

/// Conjugate pairs of a digit: units where it has exactly two positions.
List<(SosUnit, int, int, int)> conjugatePairs(
  List<Set<int>> candidates,
  List<int> values,
  int value,
) {
  final pairs = <(SosUnit, int, int, int)>[];
  for (final unit in SosUnit.values) {
    for (int index = 0; index < 9; index++) {
      final positions = [
        for (final cell in unitCellsFor(unit, index))
          if (values[cell] == 0 && candidates[cell].contains(value)) cell,
      ];
      if (positions.length == 2) {
        pairs.add((unit, index, positions[0], positions[1]));
      }
    }
  }
  return pairs;
}

SosSkyscraper? skyscraperFor(List<Set<int>> candidates, List<int> values) {
  for (final byRows in [true, false]) {
    for (int value = 1; value <= 9; value++) {
      final lines = <int, List<int>>{};
      for (int line = 0; line < 9; line++) {
        final positions = [
          for (int other = 0; other < 9; other++)
            if (values[byRows ? line * 9 + other : other * 9 + line] == 0 &&
                candidates[byRows ? line * 9 + other : other * 9 + line]
                    .contains(value))
              other,
        ];
        if (positions.length == 2) lines[line] = positions;
      }
      final keys = lines.keys.toList();
      for (int i = 0; i < keys.length; i++) {
        for (int j = i + 1; j < keys.length; j++) {
          final first = keys[i];
          final second = keys[j];
          final a = lines[first]!;
          final b = lines[second]!;
          final shared = a.where(b.contains).toList();
          if (shared.length != 1) continue;
          final topA = a.firstWhere((other) => other != shared.first);
          final topB = b.firstWhere((other) => other != shared.first);
          final endA = byRows ? first * 9 + topA : topA * 9 + first;
          final endB = byRows ? second * 9 + topB : topB * 9 + second;
          final eliminations = [
            for (int index = 0; index < 81; index++)
              if (values[index] == 0 &&
                  index != endA &&
                  index != endB &&
                  candidates[index].contains(value) &&
                  sees(endA, index) &&
                  sees(endB, index))
                SosElimination(index ~/ 9, index % 9, value),
          ];
          if (eliminations.isEmpty) continue;
          return SosSkyscraper(
            value: value,
            first: first,
            second: second,
            pattern: [
              byRows ? first * 9 + a[0] : a[0] * 9 + first,
              byRows ? first * 9 + a[1] : a[1] * 9 + first,
              byRows ? second * 9 + b[0] : b[0] * 9 + second,
              byRows ? second * 9 + b[1] : b[1] * 9 + second,
            ],
            eliminations: eliminations,
            byRows: byRows,
          );
        }
      }
    }
  }
  return null;
}

SosEmptyRectangle? emptyRectangleFor(
  List<Set<int>> candidates,
  List<int> values,
) {
  for (int box = 0; box < 9; box++) {
    final boxCells = unitCellsFor(SosUnit.box, box);
    for (int value = 1; value <= 9; value++) {
      final positions = [
        for (final cell in boxCells)
          if (values[cell] == 0 && candidates[cell].contains(value)) cell,
      ];
      if (positions.length < 2) continue;
      final rows = {for (final cell in positions) cell ~/ 9};
      final cols = {for (final cell in positions) cell % 9};
      // An L: the candidates lie on one row and one column, using both.
      if (rows.length != 2 || cols.length != 2) continue;
      for (final row in rows) {
        for (final col in cols) {
          final onRow = positions.where((cell) => cell ~/ 9 == row);
          final onCol = positions.where((cell) => cell % 9 == col);
          if (onRow.isEmpty || onCol.isEmpty) continue;
          // Both ends of the L must be inside the box, and the row and column
          // must each have a conjugate pair reaching outside it.
          final rowPair = [
            for (int c = 0; c < 9; c++)
              if (values[row * 9 + c] == 0 &&
                  candidates[row * 9 + c].contains(value))
                c,
          ];
          final colPair = [
            for (int r = 0; r < 9; r++)
              if (values[r * 9 + col] == 0 &&
                  candidates[r * 9 + col].contains(value))
                r,
          ];
          if (rowPair.length != 2 || colPair.length != 2) continue;
          // The pair on the row reaches a column, the pair on the column
          // reaches a row: they cross outside the box.
          final partnerColumn = rowPair.firstWhere((c) => c ~/ 3 != box % 3);
          final partnerRow = colPair.firstWhere((r) => r ~/ 3 != box ~/ 3);
          final target = partnerRow * 9 + partnerColumn;
          if (values[target] != 0 || !candidates[target].contains(value)) {
            continue;
          }
          return SosEmptyRectangle(
            value: value,
            boxIndex: box,
            row: row,
            col: col,
            pattern: positions,
            eliminations: [SosElimination(partnerRow, partnerColumn, value)],
          );
        }
      }
    }
  }
  return null;
}

SosWWing? wWingFor(List<Set<int>> candidates, List<int> values) {
  final bivalue = [
    for (int index = 0; index < 81; index++)
      if (values[index] == 0 && candidates[index].length == 2) index,
  ];
  for (int i = 0; i < bivalue.length; i++) {
    for (int j = i + 1; j < bivalue.length; j++) {
      final first = bivalue[i];
      final second = bivalue[j];
      if (!setEquals(candidates[first], candidates[second])) continue;
      if (sees(first, second)) continue;
      final digits = candidates[first].toList()..sort();
      for (final linked in digits) {
        final removed = digits.firstWhere((digit) => digit != linked);
        for (final (_, _, p, q) in conjugatePairs(candidates, values, linked)) {
          final works =
              (sees(p, first) && sees(q, second)) ||
              (sees(q, first) && sees(p, second));
          if (!works) continue;
          final eliminations = [
            for (int index = 0; index < 81; index++)
              if (values[index] == 0 &&
                  index != first &&
                  index != second &&
                  candidates[index].contains(removed) &&
                  sees(first, index) &&
                  sees(second, index))
                SosElimination(index ~/ 9, index % 9, removed),
          ];
          if (eliminations.isEmpty) continue;
          return SosWWing(
            first: first,
            second: second,
            link: [p, q],
            digits: digits,
            removed: removed,
            eliminations: eliminations,
          );
        }
      }
    }
  }
  return null;
}

SosColoring? coloringFor(List<Set<int>> candidates, List<int> values) {
  for (int value = 1; value <= 9; value++) {
    final pairs = conjugatePairs(candidates, values, value);
    if (pairs.isEmpty) continue;
    final neighbours = <int, List<int>>{};
    for (final (_, _, a, b) in pairs) {
      neighbours.putIfAbsent(a, () => []).add(b);
      neighbours.putIfAbsent(b, () => []).add(a);
    }
    final colour = <int, int>{};
    for (final start in neighbours.keys) {
      if (colour.containsKey(start)) continue;
      // Breadth first, alternating colours.
      colour[start] = 0;
      final queue = [start];
      while (queue.isNotEmpty) {
        final cell = queue.removeAt(0);
        for (final next in neighbours[cell] ?? const <int>[]) {
          if (colour.containsKey(next)) continue;
          colour[next] = 1 - colour[cell]!;
          queue.add(next);
        }
      }
      final chain = colour.keys.toList();
      // A colour that appears twice in a unit is impossible.
      for (final shade in [0, 1]) {
        final shadeCells = [
          for (final cell in chain)
            if (colour[cell] == shade) cell,
        ];
        for (int i = 0; i < shadeCells.length; i++) {
          for (int j = i + 1; j < shadeCells.length; j++) {
            if (!sees(shadeCells[i], shadeCells[j])) continue;
            final falseCells = shadeCells;
            return SosColoring(
              value: value,
              chain: chain,
              falseCells: falseCells,
              eliminations: [
                for (final cell in falseCells)
                  SosElimination(cell ~/ 9, cell % 9, value),
              ],
            );
          }
        }
      }
      // A cell that sees both colours cannot hold the digit.
      final eliminations = [
        for (int index = 0; index < 81; index++)
          if (values[index] == 0 &&
              !colour.containsKey(index) &&
              candidates[index].contains(value) &&
              chain.any((cell) => colour[cell] == 0 && sees(cell, index)) &&
              chain.any((cell) => colour[cell] == 1 && sees(cell, index)))
            SosElimination(index ~/ 9, index % 9, value),
      ];
      if (eliminations.isNotEmpty) {
        return SosColoring(
          value: value,
          chain: chain,
          falseCells: const [],
          eliminations: eliminations,
        );
      }
    }
  }
  return null;
}

SosUniqueRectangle? uniqueRectangleFor(
  List<Set<int>> candidates,
  List<int> values,
) {
  for (int r1 = 0; r1 < 9; r1++) {
    for (int r2 = r1 + 1; r2 < 9; r2++) {
      for (int c1 = 0; c1 < 9; c1++) {
        for (int c2 = c1 + 1; c2 < 9; c2++) {
          // The four cells must sit in exactly two boxes.
          final boxOfTopLeft = (r1 ~/ 3) * 3 + c1 ~/ 3;
          final boxOfTopRight = (r1 ~/ 3) * 3 + c2 ~/ 3;
          if (boxOfTopLeft == boxOfTopRight) continue;
          if ((r2 ~/ 3) * 3 + c1 ~/ 3 != boxOfTopLeft) continue;
          if ((r2 ~/ 3) * 3 + c2 ~/ 3 != boxOfTopRight) continue;
          final corners = [r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2];
          if (corners.any((cell) => values[cell] != 0)) continue;
          final pairs = [
            for (final cell in corners)
              if (candidates[cell].length == 2) cell,
          ];
          if (pairs.length != 3) continue;
          final digits = candidates[pairs[0]];
          if (!pairs.every((cell) => setEquals(candidates[cell], digits))) {
            continue;
          }
          final target = corners.firstWhere((cell) => !pairs.contains(cell));
          if (candidates[target].length < 3) continue;
          final eliminations = [
            for (final digit in digits)
              if (candidates[target].contains(digit))
                SosElimination(target ~/ 9, target % 9, digit),
          ];
          if (eliminations.isEmpty) continue;
          return SosUniqueRectangle(
            digits: digits.toList()..sort(),
            rectangle: corners,
            target: target,
            eliminations: eliminations,
          );
        }
      }
    }
  }
  return null;
}

SosXYChain? xyChainFor(List<Set<int>> candidates, List<int> values) {
  final bivalue = [
    for (int index = 0; index < 81; index++)
      if (values[index] == 0 && candidates[index].length == 2) index,
  ];
  for (final start in bivalue) {
    for (final target in candidates[start]) {
      final exit = candidates[start].firstWhere((digit) => digit != target);
      final chain = <int>[start];
      final result = _walkChain(
        candidates,
        values,
        bivalue,
        chain,
        exit,
        target,
      );
      if (result != null) return result;
    }
  }
  return null;
}

SosXYChain? _walkChain(
  List<Set<int>> candidates,
  List<int> values,
  List<int> bivalue,
  List<int> chain,
  int exit,
  int target,
) {
  if (chain.length > 8) return null;
  final last = chain.last;
  for (final next in bivalue) {
    if (chain.contains(next)) continue;
    if (!sees(last, next)) continue;
    if (!candidates[next].contains(exit)) continue;
    final nextExit = candidates[next].firstWhere((digit) => digit != exit);
    if (nextExit == target && chain.length >= 2) {
      // The chain closes on the target digit: both ends cannot be false.
      final end = next;
      final eliminations = [
        for (int index = 0; index < 81; index++)
          if (values[index] == 0 &&
              index != chain.first &&
              index != end &&
              candidates[index].contains(target) &&
              sees(chain.first, index) &&
              sees(end, index))
            SosElimination(index ~/ 9, index % 9, target),
      ];
      if (eliminations.isNotEmpty) {
        return SosXYChain(
          value: target,
          chain: [...chain, end],
          eliminations: eliminations,
        );
      }
      continue;
    }
    if (nextExit == target) continue;
    chain.add(next);
    final result = _walkChain(
      candidates,
      values,
      bivalue,
      chain,
      nextExit,
      target,
    );
    chain.removeLast();
    if (result != null) return result;
  }
  return null;
}
