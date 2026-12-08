/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'package:flutter/foundation.dart';

/// What the SOS found on the current grid. It never fills a cell: it names the
/// technique and the cells, so the player makes the move.
sealed class SosHint {
  const SosHint();
}

enum SosUnit { row, column, box }

/// A cell with a single candidate.
class SosNakedSingle extends SosHint {
  const SosNakedSingle(this.row, this.col, this.value);
  final int row;
  final int col;
  final int value;
}

/// A digit that fits in only one cell of a row, column or box.
class SosHiddenSingle extends SosHint {
  const SosHiddenSingle(this.row, this.col, this.value, this.unit, this.index);
  final int row;
  final int col;
  final int value;
  final SosUnit unit;

  /// 0 based index of the unit (row, column or box).
  final int index;
}

/// A digit that forms an X-Wing, and the candidates it removes.
class SosXWing extends SosHint {
  const SosXWing(
    this.value,
    this.first,
    this.second,
    this.eliminations, {
    required this.byRows,
  });

  final int value;

  /// The two rows (or columns) of the pattern.
  final int first;
  final int second;

  /// Cells (row, col) where the digit can be removed.
  final List<(int, int)> eliminations;

  /// True when the pattern is on rows (eliminate in columns).
  final bool byRows;
}

/// The techniques SOS knows, simplest first.
enum SosTechnique { nakedSingle, hiddenSingle, xWing }

/// Candidates of every cell: the digits not already used in its row, column and
/// box. Filled cells get an empty set.
List<Set<int>> candidatesFor(List<int> values) {
  final candidates = List<Set<int>>.generate(81, (_) => <int>{});
  for (int index = 0; index < 81; index++) {
    if (values[index] != 0) continue;
    final row = index ~/ 9;
    final col = index % 9;
    final used = <int>{};
    for (int i = 0; i < 9; i++) {
      used.add(values[row * 9 + i]);
      used.add(values[i * 9 + col]);
    }
    final boxRow = row ~/ 3 * 3;
    final boxCol = col ~/ 3 * 3;
    for (int r = boxRow; r < boxRow + 3; r++) {
      for (int c = boxCol; c < boxCol + 3; c++) {
        used.add(values[r * 9 + c]);
      }
    }
    candidates[index] = {
      for (int value = 1; value <= 9; value++)
        if (!used.contains(value)) value,
    };
  }
  return candidates;
}

/// The first technique that applies, from the simplest one.
SosHint? findHint(List<int> values) =>
    nakedSingleFrom(values) ?? hiddenSingleFrom(values) ?? xWingFrom(values);

SosHint? nakedSingleFrom(List<int> values) =>
    nakedSingleFor(candidatesFor(values), values);

@visibleForTesting
SosHint? nakedSingleFor(List<Set<int>> candidates, List<int> values) {
  for (int index = 0; index < 81; index++) {
    if (values[index] != 0) continue;
    if (candidates[index].length == 1) {
      return SosNakedSingle(index ~/ 9, index % 9, candidates[index].first);
    }
  }
  return null;
}

SosHint? hiddenSingleFrom(List<int> values) =>
    hiddenSingleFor(candidatesFor(values), values);

@visibleForTesting
SosHint? hiddenSingleFor(List<Set<int>> candidates, List<int> values) {
  for (final unit in SosUnit.values) {
    for (int index = 0; index < 9; index++) {
      for (int value = 1; value <= 9; value++) {
        int? found;
        var count = 0;
        for (final cell in _unitCells(unit, index)) {
          if (values[cell] != 0) continue;
          if (!candidates[cell].contains(value)) continue;
          count++;
          found = cell;
        }
        if (count == 1) {
          return SosHiddenSingle(found! ~/ 9, found % 9, value, unit, index);
        }
      }
    }
  }
  return null;
}

SosXWing? xWingFrom(List<int> values) =>
    xWingFor(candidatesFor(values), values);

@visibleForTesting
SosXWing? xWingFor(List<Set<int>> candidates, List<int> values) {
  for (final byRows in [true, false]) {
    for (int value = 1; value <= 9; value++) {
      // Lines where the digit has exactly two positions.
      final lines = <int, List<int>>{};
      for (int line = 0; line < 9; line++) {
        final positions = <int>[];
        for (int other = 0; other < 9; other++) {
          final index = byRows ? line * 9 + other : other * 9 + line;
          if (values[index] == 0 && candidates[index].contains(value)) {
            positions.add(other);
          }
        }
        if (positions.length == 2) lines[line] = positions;
      }
      final keys = lines.keys.toList();
      for (int i = 0; i < keys.length; i++) {
        for (int j = i + 1; j < keys.length; j++) {
          final first = keys[i];
          final second = keys[j];
          final a = lines[first]!;
          final b = lines[second]!;
          if (a[0] != b[0] || a[1] != b[1]) continue;
          final eliminations = <(int, int)>[];
          for (int line = 0; line < 9; line++) {
            if (line == first || line == second) continue;
            for (final other in a) {
              final index = byRows ? line * 9 + other : other * 9 + line;
              if (values[index] == 0 && candidates[index].contains(value)) {
                eliminations.add((index ~/ 9, index % 9));
              }
            }
          }
          if (eliminations.isNotEmpty) {
            return SosXWing(value, first, second, eliminations, byRows: byRows);
          }
        }
      }
    }
  }
  return null;
}

@visibleForTesting
List<int> unitCellsFor(SosUnit unit, int index) => _unitCells(unit, index);

List<int> _unitCells(SosUnit unit, int index) {
  switch (unit) {
    case SosUnit.row:
      return [for (int col = 0; col < 9; col++) index * 9 + col];
    case SosUnit.column:
      return [for (int row = 0; row < 9; row++) row * 9 + index];
    case SosUnit.box:
      final startRow = index ~/ 3 * 3;
      final startCol = index % 3 * 3;
      return [
        for (int r = startRow; r < startRow + 3; r++)
          for (int c = startCol; c < startCol + 3; c++) r * 9 + c,
      ];
  }
}
