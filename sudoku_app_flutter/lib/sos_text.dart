/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'game.dart';
import 'l10n/app_localizations.dart';
import 'sos.dart';

String sosCellName(int index) => 'R${index ~/ 9 + 1}C${index % 9 + 1}';

String sosUnitName(SosUnit unit, int index, AppLocalizations l10n) =>
    switch (unit) {
      SosUnit.row => l10n.sosUnitRow(index + 1),
      SosUnit.column => l10n.sosUnitColumn(index + 1),
      SosUnit.box => l10n.sosUnitBox(index + 1),
    };

String sosCells(List<int> indexes) => indexes.map(sosCellName).join(', ');

String sosDigits(List<int> values) => values.join(' e ');

String sosTitle(SosHint hint, AppLocalizations l10n) =>
    switch (hint.technique) {
      SosTechnique.nakedSingle => l10n.sosNakedSingle,
      SosTechnique.hiddenSingle => l10n.sosHiddenSingle,
      SosTechnique.lockedPointing ||
      SosTechnique.lockedClaiming => l10n.sosLockedCandidates,
      SosTechnique.nakedPair => l10n.sosNakedPairTitle,
      SosTechnique.hiddenPair => l10n.sosHiddenPairTitle,
      SosTechnique.nakedTriple => l10n.sosNakedTripleTitle,
      SosTechnique.hiddenTriple => l10n.sosHiddenTripleTitle,
      SosTechnique.xWing => l10n.sosXWing,
      SosTechnique.xyWing => l10n.sosXYWingTitle,
      SosTechnique.swordfish => l10n.sosSwordfishTitle,
      SosTechnique.skyscraper => l10n.sosSkyscraperTitle,
      SosTechnique.emptyRectangle => l10n.sosEmptyRectangleTitle,
      SosTechnique.wWing => l10n.sosWWingTitle,
      SosTechnique.simpleColoring => l10n.sosColoringTitle,
      SosTechnique.uniqueRectangle => l10n.sosUniqueRectangleTitle,
      SosTechnique.xyChain => l10n.sosXYChainTitle,
    };

String sosDescription(SosHint? hint, AppLocalizations l10n) {
  switch (hint) {
    case SosNakedSingle(:final row, :final col, :final value):
      return l10n.sosNakedSingleText(row + 1, col + 1, value);
    case SosHiddenSingle(
      :final row,
      :final col,
      :final value,
      :final unit,
      :final index,
    ):
      final row1 = row + 1;
      final col1 = col + 1;
      return switch (unit) {
        SosUnit.row => l10n.sosHiddenSingleRowText(
          index + 1,
          value,
          row1,
          col1,
        ),
        SosUnit.column => l10n.sosHiddenSingleColumnText(
          index + 1,
          value,
          row1,
          col1,
        ),
        SosUnit.box => l10n.sosHiddenSingleBoxText(
          index + 1,
          value,
          row1,
          col1,
        ),
      };
    case SosLockedCandidates(
      :final pointing,
      :final value,
      :final lineUnit,
      :final lineIndex,
      :final boxIndex,
      :final eliminations,
    ):
      final box = l10n.sosUnitBox(boxIndex + 1);
      final line = sosUnitName(lineUnit, lineIndex, l10n);
      return pointing
          ? l10n.sosLockedPointingText(box, line, value, eliminations.length)
          : l10n.sosLockedClaimingText(line, box, value, eliminations.length);
    case SosSubset(
      :final technique,
      :final unit,
      :final unitIndex,
      :final values,
      :final pattern,
      :final eliminations,
    ):
      final unitName = sosUnitName(unit, unitIndex, l10n);
      final naked =
          technique == SosTechnique.nakedPair ||
          technique == SosTechnique.nakedTriple;
      return naked
          ? l10n.sosNakedSubsetText(
              eliminations.length,
              sosCells(pattern),
              unitName,
              sosDigits(values),
            )
          : l10n.sosHiddenSubsetText(
              eliminations.length,
              sosCells(pattern),
              unitName,
              sosDigits(values),
            );
    case SosXWing(
      :final value,
      :final first,
      :final second,
      :final eliminations,
      :final byRows,
    ):
      final cols = {for (final e in eliminations) e.col}.toList()..sort();
      final rows = {for (final e in eliminations) e.row}.toList()..sort();
      return byRows
          ? l10n.sosXWingRowsText(
              value,
              first + 1,
              second + 1,
              cols.isNotEmpty ? cols.first + 1 : 0,
              cols.length > 1 ? cols.last + 1 : (cols.first + 1),
              eliminations.length,
            )
          : l10n.sosXWingColumnsText(
              value,
              first + 1,
              second + 1,
              rows.isNotEmpty ? rows.first + 1 : 0,
              rows.length > 1 ? rows.last + 1 : (rows.first + 1),
              eliminations.length,
            );
    case SosXYWing(
      :final pivot,
      :final firstPincer,
      :final secondPincer,
      :final pivotValues,
      :final removed,
      :final eliminations,
    ):
      return l10n.sosXYWingText(
        removed,
        eliminations.length,
        sosDigits(pivotValues),
        sosCellName(pivot),
        sosCellName(firstPincer),
        sosCellName(secondPincer),
      );
    case SosSwordfish(:final value, :final lines, :final eliminations):
      return l10n.sosSwordfishText(
        value,
        eliminations.length,
        lines.map((line) => line + 1).join(', '),
      );
    case SosSkyscraper(
      :final value,
      :final first,
      :final second,
      :final eliminations,
      :final byRows,
    ):
      return l10n.sosSkyscraperText(
        value,
        byRows ? l10n.sosUnitRow(first + 1) : l10n.sosUnitColumn(first + 1),
        byRows ? l10n.sosUnitRow(second + 1) : l10n.sosUnitColumn(second + 1),
        eliminations.length,
      );
    case SosEmptyRectangle(:final value, :final boxIndex, :final eliminations):
      return l10n.sosEmptyRectangleText(
        value,
        l10n.sosUnitBox(boxIndex + 1),
        eliminations.length,
      );
    case SosWWing(
      :final first,
      :final second,
      :final digits,
      :final removed,
      :final eliminations,
    ):
      return l10n.sosWWingText(
        sosCellName(first),
        sosCellName(second),
        sosDigits(digits),
        digits.firstWhere((digit) => digit != removed),
        removed,
        eliminations.length,
      );
    case SosColoring(:final value, :final chain):
      return l10n.sosColoringText(value, chain.length);
    case SosUniqueRectangle(
      :final digits,
      :final rectangle,
      :final target,
      :final eliminations,
    ):
      return l10n.sosUniqueRectangleText(
        sosDigits(digits),
        sosCells(rectangle),
        eliminations.map((e) => e.value).toSet().join(' e '),
        sosCellName(target),
      );
    case SosXYChain(:final value, :final chain, :final eliminations):
      return l10n.sosXYChainText(
        value,
        chain.map(sosCellName).join(' → '),
        eliminations.length,
      );
    case null:
      return l10n.sosNone;
  }
}

/// The candidates SOS is using for the cells of the pattern, so the player can
/// check the claim against the board.
String sosCandidatesOf(SosHint hint, GameController game) => [
  for (final index in hint.cells.take(6))
    '${sosCellName(index)} {${(game.autoCandidates[index].toList()..sort()).join(',')}}',
].join(' · ');

/// What the player has to do, spelled out: place a digit or remove candidates,
/// grouped by cell.
String? sosAction(SosHint hint, AppLocalizations l10n) {
  final placement = hint.placement;
  if (placement != null) {
    return l10n.sosPlacement(
      placement.value,
      sosCellName(placement.row * 9 + placement.col),
    );
  }
  if (hint.eliminations.isEmpty) return null;
  final byCell = <int, List<int>>{};
  for (final elimination in hint.eliminations) {
    final index = elimination.row * 9 + elimination.col;
    byCell.putIfAbsent(index, () => []).add(elimination.value);
  }
  final parts = [
    for (final entry in byCell.entries)
      '${sosCellName(entry.key)} {${(entry.value..sort()).join(',')}}',
  ];
  return l10n.sosEliminations(parts.join(' · '));
}
