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

part 'sos_advanced.dart';

/// What SOS found on the current grid. It never fills a cell: it names the
/// technique and the cells, so the player makes the move.
///
/// Every hint carries the pattern cells (to highlight), the candidates it
/// removes and, when the technique places a digit, the placement.
sealed class SosHint {
  const SosHint();

  SosTechnique get technique;

  /// Board indices involved in the pattern, for highlighting.
  List<int> get cells;

  List<SosElimination> get eliminations => const [];

  /// Row, column and digit the technique lets the player place, if any.
  ({int row, int col, int value})? get placement => null;
}

class SosElimination {
  const SosElimination(this.row, this.col, this.value);
  final int row;
  final int col;
  final int value;

  @override
  bool operator ==(Object other) =>
      other is SosElimination &&
      other.row == row &&
      other.col == col &&
      other.value == value;

  @override
  int get hashCode => Object.hash(row, col, value);

  @override
  String toString() => 'R${row + 1}C${col + 1}=$value';
}

/// Ordered from the simplest technique SOS knows.
enum SosTechnique {
  nakedSingle,
  hiddenSingle,
  lockedPointing,
  lockedClaiming,
  nakedPair,
  hiddenPair,
  nakedTriple,
  hiddenTriple,
  xWing,
  xyWing,
  swordfish,
  skyscraper,
  emptyRectangle,
  wWing,
  simpleColoring,
  uniqueRectangle,
  xyChain,
}

enum SosUnit { row, column, box }

class SosNakedSingle extends SosHint {
  const SosNakedSingle(this.row, this.col, this.value);
  final int row;
  final int col;
  final int value;

  @override
  SosTechnique get technique => SosTechnique.nakedSingle;
  @override
  List<int> get cells => [row * 9 + col];
  @override
  ({int row, int col, int value}) get placement =>
      (row: row, col: col, value: value);
}

class SosHiddenSingle extends SosHint {
  const SosHiddenSingle(this.row, this.col, this.value, this.unit, this.index);
  final int row;
  final int col;
  final int value;
  final SosUnit unit;

  /// 0 based index of the unit (row, column or box).
  final int index;

  @override
  SosTechnique get technique => SosTechnique.hiddenSingle;
  @override
  List<int> get cells => [row * 9 + col];
  @override
  ({int row, int col, int value}) get placement =>
      (row: row, col: col, value: value);
}

/// Locked candidates: a digit confined to a box inside one line (pointing) or
/// to a line inside one box (claiming).
class SosLockedCandidates extends SosHint {
  const SosLockedCandidates({
    required this.pointing,
    required this.value,
    required this.lineUnit,
    required this.lineIndex,
    required this.boxIndex,
    required this.pattern,
    required this.eliminations,
  });

  final bool pointing;
  final int value;

  /// The line the digit is confined to (row or column), both for pointing and
  /// for claiming.
  final SosUnit lineUnit;
  final int lineIndex;
  final int boxIndex;
  final List<int> pattern;

  @override
  final List<SosElimination> eliminations;

  @override
  SosTechnique get technique =>
      pointing ? SosTechnique.lockedPointing : SosTechnique.lockedClaiming;
  @override
  List<int> get cells => pattern;
}

/// A naked or hidden pair/triple in one unit.
class SosSubset extends SosHint {
  const SosSubset({
    required this.technique,
    required this.unit,
    required this.unitIndex,
    required this.values,
    required this.pattern,
    required this.eliminations,
  });

  @override
  final SosTechnique technique;
  final SosUnit unit;
  final int unitIndex;
  final List<int> values;
  final List<int> pattern;

  @override
  final List<SosElimination> eliminations;

  @override
  List<int> get cells => pattern;
}

class SosXWing extends SosHint {
  const SosXWing(
    this.value,
    this.first,
    this.second,
    this.pattern,
    this._eliminations, {
    required this.byRows,
  });

  final int value;
  final int first;
  final int second;
  final List<int> pattern;
  final List<SosElimination> _eliminations;

  /// True when the pattern is on rows (eliminate in columns).
  final bool byRows;

  @override
  SosTechnique get technique => SosTechnique.xWing;
  @override
  List<SosElimination> get eliminations => _eliminations;
  @override
  List<int> get cells => pattern;
}

/// Three bivalue cells: pivot AB, pincers AC and BC.
class SosXYWing extends SosHint {
  const SosXYWing({
    required this.pivot,
    required this.firstPincer,
    required this.secondPincer,
    required this.pivotValues,
    required this.removed,
    required this.eliminations,
  });

  final int pivot;
  final int firstPincer;
  final int secondPincer;
  final List<int> pivotValues;

  /// The digit that can be removed from cells seeing both pincers.
  final int removed;

  @override
  final List<SosElimination> eliminations;

  @override
  SosTechnique get technique => SosTechnique.xyWing;
  @override
  List<int> get cells => [pivot, firstPincer, secondPincer];
}

class SosSwordfish extends SosHint {
  const SosSwordfish({
    required this.value,
    required this.lines,
    required this.pattern,
    required this.eliminations,
    required this.byRows,
  });

  final int value;
  final List<int> lines;
  final List<int> pattern;

  @override
  final List<SosElimination> eliminations;

  /// True when the three lines are rows (eliminate in columns).
  final bool byRows;

  @override
  SosTechnique get technique => SosTechnique.swordfish;
  @override
  List<int> get cells => pattern;
}

/// Candidates of every cell: the digits not already used in its row, column and
/// box, restricted to the player's notes when a cell has some. Filled cells get
/// an empty set.
List<Set<int>> candidatesFor(List<int> values, {List<Set<int>>? notes}) {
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
    final written = notes?[index];
    if (written != null && written.isNotEmpty) {
      // What the player has already crossed out counts: otherwise SOS would
      // keep proposing the same elimination after it has been done.
      candidates[index] = candidates[index].intersection(written);
    }
  }
  return candidates;
}

/// The first technique that applies, from the simplest one.
///
/// [notes] are the player's pencil marks: they narrow the candidates, so a
/// suggestion the player has already acted on moves on. [solution], when
/// given, is only used to throw away a placement that contradicts it (a wrong
/// note must not make SOS suggest a wrong digit).
SosHint? findHint(
  List<int> values, {
  List<Set<int>>? notes,
  List<int>? solution,
}) {
  final candidates = candidatesFor(values, notes: notes);
  final hint =
      nakedSingleFor(candidates, values) ??
      hiddenSingleFor(candidates, values) ??
      lockedCandidatesFor(candidates, values) ??
      subsetFor(candidates, values) ??
      xWingFor(candidates, values) ??
      xyWingFor(candidates, values) ??
      swordfishFor(candidates, values) ??
      skyscraperFor(candidates, values) ??
      emptyRectangleFor(candidates, values) ??
      wWingFor(candidates, values) ??
      coloringFor(candidates, values) ??
      uniqueRectangleFor(candidates, values) ??
      xyChainFor(candidates, values);
  final placement = hint?.placement;
  if (placement != null &&
      solution != null &&
      solution[placement.row * 9 + placement.col] != placement.value) {
    return null;
  }
  return hint;
}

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

@visibleForTesting
SosHint? hiddenSingleFor(List<Set<int>> candidates, List<int> values) {
  for (final unit in SosUnit.values) {
    for (int index = 0; index < 9; index++) {
      for (int value = 1; value <= 9; value++) {
        int? found;
        var count = 0;
        for (final cell in unitCellsFor(unit, index)) {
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

@visibleForTesting
SosHint? lockedCandidatesFor(List<Set<int>> candidates, List<int> values) {
  // Pointing: inside a box a digit is confined to one row or column.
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
      if (rows.length == 1) {
        final row = rows.first;
        final eliminations = [
          for (int col = 0; col < 9; col++)
            if (col ~/ 3 != box % 3 &&
                values[row * 9 + col] == 0 &&
                candidates[row * 9 + col].contains(value))
              SosElimination(row, col, value),
        ];
        if (eliminations.isNotEmpty) {
          return SosLockedCandidates(
            pointing: true,
            value: value,
            lineUnit: SosUnit.row,
            lineIndex: row,
            boxIndex: box,
            pattern: positions,
            eliminations: eliminations,
          );
        }
      }
      if (cols.length == 1) {
        final col = cols.first;
        final eliminations = [
          for (int row = 0; row < 9; row++)
            if (row ~/ 3 != box ~/ 3 &&
                values[row * 9 + col] == 0 &&
                candidates[row * 9 + col].contains(value))
              SosElimination(row, col, value),
        ];
        if (eliminations.isNotEmpty) {
          return SosLockedCandidates(
            pointing: true,
            value: value,
            lineUnit: SosUnit.column,
            lineIndex: col,
            boxIndex: box,
            pattern: positions,
            eliminations: eliminations,
          );
        }
      }
    }
  }

  // Claiming: inside a row or column a digit is confined to one box.
  for (final unit in [SosUnit.row, SosUnit.column]) {
    for (int index = 0; index < 9; index++) {
      final unitCells = unitCellsFor(unit, index);
      for (int value = 1; value <= 9; value++) {
        final positions = [
          for (final cell in unitCells)
            if (values[cell] == 0 && candidates[cell].contains(value)) cell,
        ];
        if (positions.length < 2) continue;
        final boxes = {for (final cell in positions) _boxOf(cell)};
        if (boxes.length != 1) continue;
        final box = boxes.first;
        final eliminations = [
          for (final cell in unitCellsFor(SosUnit.box, box))
            if (!unitCells.contains(cell) &&
                values[cell] == 0 &&
                candidates[cell].contains(value))
              SosElimination(cell ~/ 9, cell % 9, value),
        ];
        if (eliminations.isNotEmpty) {
          return SosLockedCandidates(
            pointing: false,
            value: value,
            lineUnit: unit,
            lineIndex: index,
            boxIndex: box,
            pattern: positions,
            eliminations: eliminations,
          );
        }
      }
    }
  }
  return null;
}

/// Naked and hidden pairs and triples, in that order.
@visibleForTesting
SosHint? subsetFor(List<Set<int>> candidates, List<int> values) {
  for (final size in [2, 3]) {
    final naked = _nakedSubset(candidates, values, size);
    if (naked != null) return naked;
    final hidden = _hiddenSubset(candidates, values, size);
    if (hidden != null) return hidden;
  }
  return null;
}

SosHint? _nakedSubset(List<Set<int>> candidates, List<int> values, int size) {
  for (final unit in SosUnit.values) {
    for (int index = 0; index < 9; index++) {
      final unitCells = unitCellsFor(unit, index);
      final open = [
        for (final cell in unitCells)
          if (values[cell] == 0 && candidates[cell].length == size) cell,
      ];
      if (open.length < size) continue;
      for (final combo in _combinations(open, size)) {
        final union = <int>{for (final cell in combo) ...candidates[cell]};
        if (union.length != size) continue;
        final eliminations = [
          for (final cell in unitCells)
            if (!combo.contains(cell) && values[cell] == 0)
              for (final value in union)
                if (candidates[cell].contains(value))
                  SosElimination(cell ~/ 9, cell % 9, value),
        ];
        if (eliminations.isEmpty) continue;
        return SosSubset(
          technique: size == 2
              ? SosTechnique.nakedPair
              : SosTechnique.nakedTriple,
          unit: unit,
          unitIndex: index,
          values: union.toList()..sort(),
          pattern: combo,
          eliminations: eliminations,
        );
      }
    }
  }
  return null;
}

SosHint? _hiddenSubset(List<Set<int>> candidates, List<int> values, int size) {
  for (final unit in SosUnit.values) {
    for (int index = 0; index < 9; index++) {
      final unitCells = unitCellsFor(unit, index);
      final positions = <int, List<int>>{};
      for (int value = 1; value <= 9; value++) {
        final cells = [
          for (final cell in unitCells)
            if (values[cell] == 0 && candidates[cell].contains(value)) cell,
        ];
        if (cells.length >= 2 && cells.length <= size) {
          positions[value] = cells;
        }
      }
      final digits = positions.keys.toList();
      if (digits.length < size) continue;
      for (final combo in _combinations(digits, size)) {
        final cells = <int>{for (final value in combo) ...positions[value]!};
        if (cells.length != size) continue;
        final eliminations = [
          for (final cell in cells)
            for (final value in candidates[cell])
              if (!combo.contains(value))
                SosElimination(cell ~/ 9, cell % 9, value),
        ];
        if (eliminations.isEmpty) continue;
        return SosSubset(
          technique: size == 2
              ? SosTechnique.hiddenPair
              : SosTechnique.hiddenTriple,
          unit: unit,
          unitIndex: index,
          values: combo.toList()..sort(),
          pattern: cells.toList()..sort(),
          eliminations: eliminations,
        );
      }
    }
  }
  return null;
}

@visibleForTesting
SosXWing? xWingFor(List<Set<int>> candidates, List<int> values) {
  for (final byRows in [true, false]) {
    for (int value = 1; value <= 9; value++) {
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
          final eliminations = <SosElimination>[];
          for (int line = 0; line < 9; line++) {
            if (line == first || line == second) continue;
            for (final other in a) {
              final index = byRows ? line * 9 + other : other * 9 + line;
              if (values[index] == 0 && candidates[index].contains(value)) {
                eliminations.add(SosElimination(index ~/ 9, index % 9, value));
              }
            }
          }
          if (eliminations.isNotEmpty) {
            return SosXWing(
              value,
              first,
              second,
              [
                for (final other in a) ...[
                  byRows ? first * 9 + other : other * 9 + first,
                  byRows ? second * 9 + other : other * 9 + second,
                ],
              ],
              eliminations,
              byRows: byRows,
            );
          }
        }
      }
    }
  }
  return null;
}

@visibleForTesting
SosXYWing? xyWingFor(List<Set<int>> candidates, List<int> values) {
  final bivalue = [
    for (int index = 0; index < 81; index++)
      if (values[index] == 0 && candidates[index].length == 2) index,
  ];
  for (final pivot in bivalue) {
    final pivotValues = candidates[pivot].toList()..sort();
    final a = pivotValues[0];
    final b = pivotValues[1];
    final pincersA = <int>[];
    final pincersB = <int>[];
    for (final other in bivalue) {
      if (other == pivot) continue;
      if (!sees(pivot, other)) continue;
      final valuesOther = candidates[other];
      if (valuesOther.contains(a) && !valuesOther.contains(b)) {
        pincersA.add(other);
      } else if (valuesOther.contains(b) && !valuesOther.contains(a)) {
        pincersB.add(other);
      }
    }
    for (final first in pincersA) {
      for (final second in pincersB) {
        // The digit shared by the two pincers, if any, is the one removed.
        final shared = candidates[first].intersection(candidates[second]);
        if (shared.length != 1) continue;
        final removed = shared.first;
        if (removed == a || removed == b) continue;
        final eliminations = [
          for (int index = 0; index < 81; index++)
            if (values[index] == 0 &&
                index != first &&
                index != second &&
                index != pivot &&
                candidates[index].contains(removed) &&
                sees(first, index) &&
                sees(second, index))
              SosElimination(index ~/ 9, index % 9, removed),
        ];
        if (eliminations.isEmpty) continue;
        return SosXYWing(
          pivot: pivot,
          firstPincer: first,
          secondPincer: second,
          pivotValues: pivotValues,
          removed: removed,
          eliminations: eliminations,
        );
      }
    }
  }
  return null;
}

@visibleForTesting
SosSwordfish? swordfishFor(List<Set<int>> candidates, List<int> values) {
  for (final byRows in [true, false]) {
    for (int value = 1; value <= 9; value++) {
      final lines = <int, List<int>>{};
      for (int line = 0; line < 9; line++) {
        final positions = <int>[];
        for (int other = 0; other < 9; other++) {
          final index = byRows ? line * 9 + other : other * 9 + line;
          if (values[index] == 0 && candidates[index].contains(value)) {
            positions.add(other);
          }
        }
        if (positions.length >= 2 && positions.length <= 3) {
          lines[line] = positions;
        }
      }
      final keys = lines.keys.toList();
      if (keys.length < 3) continue;
      for (final combo in _combinations(keys, 3)) {
        final others = <int>{for (final line in combo) ...lines[line]!};
        if (others.length != 3) continue;
        final eliminations = [
          for (int line = 0; line < 9; line++)
            if (!combo.contains(line))
              for (final other in others)
                if (values[byRows ? line * 9 + other : other * 9 + line] == 0 &&
                    candidates[byRows ? line * 9 + other : other * 9 + line]
                        .contains(value))
                  SosElimination(
                    byRows ? line : other,
                    byRows ? other : line,
                    value,
                  ),
        ];
        if (eliminations.isEmpty) continue;
        return SosSwordfish(
          value: value,
          lines: combo,
          pattern: [
            for (final line in combo)
              for (final other in lines[line]!)
                byRows ? line * 9 + other : other * 9 + line,
          ],
          eliminations: eliminations,
          byRows: byRows,
        );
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

int _boxOf(int index) => (index ~/ 9 ~/ 3) * 3 + (index % 9 ~/ 3);

/// True when the two cells share a row, a column or a box.
@visibleForTesting
bool sees(int first, int second) =>
    first ~/ 9 == second ~/ 9 ||
    first % 9 == second % 9 ||
    _boxOf(first) == _boxOf(second);

List<List<T>> _combinations<T>(List<T> items, int size) {
  final result = <List<T>>[];
  void walk(int start, List<T> current) {
    if (current.length == size) {
      result.add([...current]);
      return;
    }
    for (int i = start; i < items.length; i++) {
      current.add(items[i]);
      walk(i + 1, current);
      current.removeLast();
    }
  }

  walk(0, []);
  return result;
}
