/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'generator.dart';

class Cell {
  Cell({
    this.value = 0,
    this.fixed = false,
    this.invalid = false,
    List<int>? notes,
  }) : notes = notes ?? <int>[];

  int value;
  bool fixed;
  bool invalid;
  final List<int> notes;

  Cell copy() =>
      Cell(value: value, fixed: fixed, invalid: invalid, notes: [...notes]);

  Map<String, Object?> toJson() => {
    'value': value,
    'fixed': fixed,
    'invalid': invalid,
    'notes': notes,
  };

  factory Cell.fromJson(Map<String, Object?> json) => Cell(
    value: json['value'] as int? ?? 0,
    fixed: json['fixed'] as bool? ?? false,
    invalid: json['invalid'] as bool? ?? false,
    notes: <int>[...?(json['notes'] as List?)?.cast<int>()],
  );
}

typedef Board = List<List<Cell>>;

Board emptyBoard() => List.generate(9, (_) => List.generate(9, (_) => Cell()));

Board boardFromDigits(List<int> digits) {
  final board = emptyBoard();
  for (int i = 0; i < 81; i++) {
    board[i ~/ 9][i % 9] = Cell(value: digits[i], fixed: digits[i] != 0);
  }
  return board;
}

Board copyBoard(Board board) => List.generate(
  9,
  (row) => List.generate(9, (col) => board[row][col].copy()),
);

/// Game state and rules, ported from the Angular SudokuService.
class GameController extends ChangeNotifier {
  GameController({this.generator = generatePuzzle});

  static const String stateKey = 'sudoku_app_state';

  final PuzzleGenerator generator;

  Board grid = emptyBoard();
  Board solution = emptyBoard();
  Board original = emptyBoard();

  Level level = Level.easy;
  int errors = 0;
  int hints = 0;
  bool notesMode = false;
  bool loading = false;
  bool completed = false;

  /// True when the UI should ask the player for a level, i.e. no game is in
  /// progress (nothing saved, or the saved puzzle was already completed).
  bool needsLevel = false;

  /// Incremented every time a puzzle is completed, so the UI can show the
  /// congratulations dialog once per completion.
  int completedCount = 0;

  ({int row, int col})? selected;

  bool get hasGame => grid.any((row) => row.any((cell) => cell.value != 0));

  Future<void> restore() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(stateKey);
    if (saved == null) {
      _askLevel();
      return;
    }
    try {
      final state = jsonDecode(saved) as Map<String, Object?>;
      grid = _boardFromJson(state['grid']);
      solution = _boardFromJson(state['solvedGrid']);
      original = _boardFromJson(state['originalGrid']);
      errors = state['errors'] as int? ?? 0;
      hints = state['hints'] as int? ?? 0;
      level = Level.fromId(state['level'] as String?);
      selected = null;
      completed = false;
      // Nothing to resume when the saved puzzle is finished or empty.
      if (_isFilled() || !hasGame) {
        _askLevel();
      } else {
        notifyListeners();
      }
    } catch (_) {
      _askLevel();
    }
  }

  void _askLevel() {
    needsLevel = true;
    notifyListeners();
  }

  /// The player closed the level chooser without picking anything.
  void skipLevelPrompt() {
    needsLevel = false;
    notifyListeners();
  }

  Future<void> newGame(Level newLevel) async {
    loading = true;
    needsLevel = false;
    level = newLevel;
    selected = null;
    completed = false;
    notifyListeners();

    final puzzle = await generator(newLevel);
    grid = boardFromDigits(puzzle.puzzle);
    solution = boardFromDigits(puzzle.solution);
    original = copyBoard(grid);
    errors = 0;
    hints = 0;
    notesMode = false;
    loading = false;
    notifyListeners();
    await _save();
  }

  void reset() {
    grid = copyBoard(original);
    errors = 0;
    hints = 0;
    selected = null;
    completed = false;
    notifyListeners();
    unawaited(_save());
  }

  void select(int row, int col) {
    selected = (row: row, col: col);
    notifyListeners();
  }

  /// Applies the number pad value to the selected cell. Zero erases.
  void input(int value) {
    final current = selected;
    if (current == null) return;
    place(current.row, current.col, value);
  }

  void place(int row, int col, int value) {
    final cell = grid[row][col];
    if (cell.fixed) return;
    if (notesMode && value != 0) {
      toggleNote(row, col, value);
      return;
    }

    cell.value = value;
    cell.invalid = false;

    if (value != 0) {
      if (!isValid()) {
        cell.invalid = true;
        errors++;
      } else {
        _removeNotesFromPeers(row, col, value);
        if (!completed && _isFilled()) {
          completed = true;
          completedCount++;
        }
      }
    }
    notifyListeners();
    unawaited(_save());
  }

  void toggleNotes() {
    notesMode = !notesMode;
    notifyListeners();
  }

  void toggleNote(int row, int col, int value) {
    if (value == 0 || grid[row][col].fixed) return;
    final notes = grid[row][col].notes;
    if (!notes.remove(value)) notes.add(value);
    notes.sort();
    notifyListeners();
    unawaited(_save());
  }

  void hint() {
    final current = selected;
    if (current == null) return;
    if (grid[current.row][current.col].fixed) return;
    final value = solution[current.row][current.col].value;
    hints++;
    place(current.row, current.col, value);
  }

  int? valueAt(int row, int col) => grid[row][col].value;

  bool isValueCompleted(int value) {
    var count = 0;
    for (final row in grid) {
      for (final cell in row) {
        if (cell.value == value) count++;
      }
    }
    return count == 9;
  }

  bool isSameSquare(int row1, int col1, int row2, int col2) =>
      (row1 ~/ 3) == (row2 ~/ 3) && (col1 ~/ 3) == (col2 ~/ 3);

  /// True when no row, column or section holds a repeated value. Cells already
  /// flagged as invalid are ignored, like the Angular implementation.
  bool isValid() {
    for (int i = 0; i < 9; i++) {
      if (!_isValidGroup([for (int j = 0; j < 9; j++) grid[i][j]])) {
        return false;
      }
      if (!_isValidGroup([for (int j = 0; j < 9; j++) grid[j][i]])) {
        return false;
      }
    }
    for (int boxRow = 0; boxRow < 3; boxRow++) {
      for (int boxCol = 0; boxCol < 3; boxCol++) {
        final group = <Cell>[];
        for (int row = 0; row < 3; row++) {
          for (int col = 0; col < 3; col++) {
            group.add(grid[boxRow * 3 + row][boxCol * 3 + col]);
          }
        }
        if (!_isValidGroup(group)) return false;
      }
    }
    return true;
  }

  static bool _isValidGroup(List<Cell> cells) {
    final seen = <int>{};
    for (final cell in cells) {
      if (cell.invalid || cell.value == 0) continue;
      if (cell.value < 1 || cell.value > 9) return false;
      if (!seen.add(cell.value)) return false;
    }
    return true;
  }

  bool _isFilled() {
    for (final row in grid) {
      for (final cell in row) {
        if (cell.value == 0) return false;
      }
    }
    return true;
  }

  void _removeNotesFromPeers(int row, int col, int value) {
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (r == row && c == col) continue;
        final inLine = r == row || c == col || isSameSquare(row, col, r, c);
        if (inLine) grid[r][c].notes.remove(value);
      }
    }
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      stateKey,
      jsonEncode({
        'grid': _boardToJson(grid),
        'solvedGrid': _boardToJson(solution),
        'originalGrid': _boardToJson(original),
        'elapsedTime': 0,
        'errors': errors,
        'hints': hints,
        'level': level.id,
      }),
    );
  }

  static List<List<Map<String, Object?>>> _boardToJson(Board board) => [
    for (final row in board) [for (final cell in row) cell.toJson()],
  ];

  static Board _boardFromJson(Object? json) => [
    for (final row in json as List)
      [
        for (final cell in row as List)
          Cell.fromJson(cell as Map<String, Object?>),
      ],
  ];
}
