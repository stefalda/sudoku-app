/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along
 * with this program; if not, write to the Free Software Foundation, Inc.,
 * 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
 */

import 'dart:math';

import 'package:qqwing/qqwing.dart';
import 'package:test/test.dart';

List<int> boardFromString(String s) => s
    .split('')
    .map((c) => c == '.' || c == '0' ? 0 : int.parse(c))
    .toList();

bool isSymmetricBoard(String board, String kind) {
  bool filled(int row, int col) => board[row * 9 + col] != '.';
  for (int i = 0; i < 9; i++) {
    for (int j = 0; j < 9; j++) {
      final bool mirror;
      switch (kind) {
        case 'mirror':
          mirror = filled(i, 8 - j);
        case 'flip':
          mirror = filled(8 - i, j);
        case 'rotate180':
          mirror = filled(8 - i, 8 - j);
        case 'rotate90':
          mirror = filled(j, 8 - i);
        default:
          throw ArgumentError(kind);
      }
      if (filled(i, j) != mirror) return false;
    }
  }
  return true;
}

void main() {
  group('cell conversions', () {
    test('sectionToCell / cellToSection', () {
      final seen = <int>{};
      for (int section = 0; section < QQWing.rowColSecSize; section++) {
        int sectionStartCell = -1;
        for (int offset = 0; offset < QQWing.rowColSecSize; offset++) {
          final cell = QQWing.sectionToCell(section, offset);
          if (offset == 0) sectionStartCell = cell;
          expect(cell, inInclusiveRange(0, QQWing.boardSize));
          expect(seen.add(cell), isTrue, reason: 'cell $cell not unique');
          expect(QQWing.cellToSection(cell), section);
          expect(QQWing.cellToSectionStartCell(cell), sectionStartCell);
          expect(QQWing.sectionToFirstCell(section), sectionStartCell);
        }
      }
    });

    test('rowColumnToCell / cellToRow / cellToColumn', () {
      final seen = <int>{};
      for (int row = 0; row < QQWing.rowColSecSize; row++) {
        for (int col = 0; col < QQWing.rowColSecSize; col++) {
          final cell = QQWing.rowColumnToCell(row, col);
          expect(cell, inInclusiveRange(0, QQWing.boardSize));
          expect(seen.add(cell), isTrue, reason: 'cell $cell not unique');
          expect(QQWing.cellToRow(cell), row);
          expect(QQWing.cellToColumn(cell), col);
          expect(QQWing.columnToFirstCell(col),
              QQWing.rowColumnToCell(0, col));
        }
        expect(QQWing.rowToFirstCell(row), QQWing.rowColumnToCell(row, 0));
      }
    });

    test('getPossibilityIndex', () {
      final seen = <int>{};
      for (int value = 0; value < QQWing.rowColSecSize; value++) {
        for (int cell = 0; cell < QQWing.boardSize; cell++) {
          expect(seen.add(QQWing.getPossibilityIndex(value, cell)), isTrue);
        }
      }
      expect(seen.length, QQWing.possibilitySize);
    });
  });

  group('solve', () {
    const puzzle =
        '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9';
    const solution =
        '193245687782961435465783921274639158658412793931578246547896312329157864816324579';

    test('solves a known puzzle exactly', () {
      final qq = QQWing()..setPrintStyle(PrintStyle.oneLine);
      expect(qq.setPuzzle(boardFromString(puzzle)), isTrue);
      expect(qq.solve(), isTrue);
      expect(qq.isSolved(), isTrue);
      expect(qq.getSolutionString(), '$solution\n');
      expect(qq.getPuzzleString(), '$puzzle\n');
    });

    test('counts a unique solution', () {
      final qq = QQWing()..setPuzzle(boardFromString(puzzle));
      expect(qq.countSolutions(), 1);
      expect(qq.countSolutionsLimited(), 1);
      expect(qq.hasUniqueSolution(), isTrue);
    });

    test('limits counting to two solutions', () {
      final qq = QQWing();
      qq.setPuzzle(List<int>.filled(QQWing.boardSize, 0));
      expect(qq.countSolutionsLimited(), 2);
    });

    test('rejects conflicting givens', () {
      final qq = QQWing();
      expect(qq.setPuzzle(boardFromString('11${List.filled(79, '.').join()}')),
          isFalse);
    });

    test('difficulty and statistics', () {
      final qq = QQWing()
        ..setRecordHistory(true)
        ..setPuzzle(boardFromString(
            '9..6...7...1..428.7..2.............81.8....45.9..4.6....7.9.5.....4.5....1..6..29'));
      expect(qq.solve(), isTrue);
      expect(qq.getGivenCount(), 26);
      expect(qq.getSingleCount(), 36);
      expect(qq.getHiddenSingleCount(), 19);
      expect(qq.getNakedPairCount(), 0);
      expect(qq.getHiddenPairCount(), 0);
      expect(qq.getPointingPairTripleCount(), 0);
      expect(qq.getBoxLineReductionCount(), 0);
      expect(qq.getGuessCount(), 0);
      expect(qq.getBacktrackCount(), 0);
      expect(qq.getDifficulty(), Difficulty.easy);
      expect(qq.getDifficultyAsString(), 'Easy');
    });

    test('random symmetry never leaves the puzzle asymmetric', () {
      // Upstream Java can return RANDOM here, which means "no symmetry".
      final qq = QQWing(random: Random(7));
      for (int i = 0; i < 5; i++) {
        expect(qq.generatePuzzleSymmetry(Symmetry.random), isTrue);
        final board =
            qq.getPuzzle().map((v) => v == 0 ? '.' : '$v').join();
        final symmetric = <String>['rotate90', 'rotate180', 'mirror', 'flip']
            .any((kind) => isSymmetricBoard(board, kind));
        expect(symmetric, isTrue, reason: board);
      }
    });

    test('generates a valid puzzle', () {
      final qq = QQWing();
      expect(qq.generatePuzzle(), isTrue);
      expect(qq.getGivenCount(), greaterThanOrEqualTo(15));
      expect(qq.hasUniqueSolution(), isTrue);
    });
  });

  group('print styles', () {
    const puzzle =
        '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9';

    QQWing board() => QQWing()..setPuzzle(boardFromString(puzzle));

    test('one line', () {
      final qq = board()..setPrintStyle(PrintStyle.oneLine);
      expect(qq.getPuzzleString(), '$puzzle\n');
    });

    test('compact', () {
      final qq = board()..setPrintStyle(PrintStyle.compact);
      final lines = qq.getPuzzleString().split('\n');
      expect(lines.sublist(0, 9).map((l) => l.length), everyElement(9));
      expect(lines[0], '.9..4...7');
      expect(lines[8], '81......9');
      expect(lines.sublist(9), everyElement(isEmpty));
    });

    test('readable', () {
      final qq = board()..setPrintStyle(PrintStyle.readable);
      final lines = qq.getPuzzleString().split('\n');
      expect(lines[0], ' . 9 . | . 4 . | . . 7');
      expect(lines[3], '-------|-------|-------');
      expect(lines[7], '-------|-------|-------');
      expect(lines[10], ' 8 1 . | . . . | . . 9');
    });

    test('csv', () {
      final qq = board()..setPrintStyle(PrintStyle.csv);
      expect(qq.getPuzzleString(), '$puzzle,');
    });
  });

  group('enums', () {
    test('difficulty parse and name', () {
      expect(Difficulty.parse('expert'), Difficulty.expert);
      expect(Difficulty.parse('INTERMEDIATE'), Difficulty.intermediate);
      expect(Difficulty.parse('any'), isNull);
      expect(Difficulty.parse('foo'), isNull);
      expect(Difficulty.parse(null), isNull);
      expect(Difficulty.intermediate.getName(), 'Intermediate');
      expect(Difficulty.unknown.getName(), 'Unknown');
    });

    test('symmetry parse and name', () {
      expect(Symmetry.parse('rotate90'), Symmetry.rotate90);
      expect(Symmetry.parse('RANDOM'), Symmetry.random);
      expect(Symmetry.parse('foo'), isNull);
      expect(Symmetry.rotate180.getName(), 'Rotate180');
    });

    test('log item description', () {
      expect(LogItem(1, LogType.given, 9, 0).getDescription(),
          'Round: 1 - Mark given (Row: 1 - Column: 1 - Value: 9)');
      expect(LogItem(3, LogType.rollback).getDescription(),
          'Round: 3 - Roll back round');
      expect(LogItem(2, LogType.hiddenPairRow, 0, 40).getDescription(),
          'Round: 2 - Remove possibilities from hidden pair in row (Row: 5 - Column: 5)');
      expect(LogItem(2, LogType.guess, 7, 80).getValue(), 7);
      expect(LogItem(2, LogType.nakedPairSection, 0, -1).getRow(), -1);
    });
  });
}
