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

import 'package:flutter/widgets.dart';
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

/// One finished game: completed, or abandoned by starting a new one.
class Score {
  Score({
    required this.level,
    required this.seconds,
    required this.errors,
    required this.hints,
    required this.finishedAt,
  });

  final String level;
  final int seconds;
  final int errors;
  final int hints;
  final DateTime finishedAt;

  Map<String, Object?> toJson() => {
    'level': level,
    'seconds': seconds,
    'errors': errors,
    'hints': hints,
    'finishedAt': finishedAt.toIso8601String(),
  };

  factory Score.fromJson(Map<String, Object?> json) => Score(
    level: json['level'] as String? ?? 'EASY',
    seconds: json['seconds'] as int? ?? 0,
    errors: json['errors'] as int? ?? 0,
    hints: json['hints'] as int? ?? 0,
    finishedAt:
        DateTime.tryParse(json['finishedAt'] as String? ?? '') ??
        DateTime.now(),
  );
}

/// Completed games ranked by playing time, best first.
List<Score> rankedScores(Iterable<Score> scores) {
  final ranked = [...scores];
  ranked.sort((a, b) => a.seconds.compareTo(b.seconds));
  return ranked;
}

/// Game state and rules, ported from the Angular SudokuService.
class GameController extends ChangeNotifier {
  GameController({
    this.generator = generatePuzzle,
    this.autoTick = true,
    this.tickInterval = const Duration(seconds: 1),
  }) {
    _lifecycle = AppLifecycleListener(onStateChange: onLifecycleChanged);
  }

  static const String stateKey = 'sudoku_app_state';
  static const String scoresKey = 'sudoku_scores';
  static const String savedStateKey = 'sudoku_saved_game';

  final PuzzleGenerator generator;

  /// Widget tests disable the periodic timer and drive [tick] themselves.
  final bool autoTick;
  final Duration tickInterval;

  final List<Score> scores = <Score>[];

  /// A game put aside with "save for later", if any.
  String? _savedState;

  /// Seconds of actual play, counted only while a game is in progress and the
  /// app is in the foreground.
  int elapsedSeconds = 0;

  bool _running = false;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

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

  /// Cell filled by the last hint, and a counter so the same cell animates
  /// again on every hint.
  ({int row, int col})? hinted;
  int hintPulse = 0;

  /// Cell filled by the player (not by a hint), with its own animation.
  ({int row, int col})? entered;
  int entryPulse = 0;

  bool get hasGame => grid.any((row) => row.any((cell) => cell.value != 0));

  Future<void> restore() async {
    final preferences = await SharedPreferences.getInstance();
    scores
      ..clear()
      ..addAll(_scoresFromJson(preferences.getString(scoresKey)));
    _savedState = preferences.getString(savedStateKey);
    final saved = preferences.getString(stateKey);
    if (saved == null) {
      _askLevel();
      return;
    }
    try {
      _applyState(jsonDecode(saved) as Map<String, Object?>);
      // Nothing to resume when the saved puzzle is finished or empty.
      if (_isFilled() || !hasGame) {
        _askLevel();
      } else {
        notifyListeners();
        _startClock();
      }
    } catch (_) {
      _askLevel();
    }
  }

  void _applyState(Map<String, Object?> state) {
    grid = _boardFromJson(state['grid']);
    solution = _boardFromJson(state['solvedGrid']);
    original = _boardFromJson(state['originalGrid']);
    errors = state['errors'] as int? ?? 0;
    hints = state['hints'] as int? ?? 0;
    level = Level.fromId(state['level'] as String?);
    elapsedSeconds = state['elapsed'] as int? ?? 0;
    selected = null;
    completed = false;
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
    _stopClock();
    elapsedSeconds = 0;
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
    _startClock();
  }

  /// Starts playing a puzzle typed in by the player.
  Future<void> startFromPuzzle(
    List<int> puzzle,
    List<int> solutionDigits,
  ) async {
    _stopClock();
    needsLevel = false;
    level = Level.custom;
    grid = boardFromDigits(puzzle);
    solution = boardFromDigits(solutionDigits);
    original = copyBoard(grid);
    errors = 0;
    hints = 0;
    notesMode = false;
    elapsedSeconds = 0;
    selected = null;
    hinted = null;
    entered = null;
    completed = false;
    notifyListeners();
    await _save();
    _startClock();
  }

  void reset() {
    grid = copyBoard(original);
    errors = 0;
    hints = 0;
    selected = null;
    completed = false;
    notifyListeners();
    unawaited(_save());
    _startClock();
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

  void place(int row, int col, int value, {bool fromHint = false}) {
    final cell = grid[row][col];
    if (cell.fixed) return;
    if (notesMode && value != 0) {
      toggleNote(row, col, value);
      return;
    }

    cell.value = value;
    cell.invalid = false;

    if (fromHint) {
      hinted = (row: row, col: col);
      hintPulse++;
    } else if (value != 0) {
      entered = (row: row, col: col);
      entryPulse++;
    }

    if (value != 0) {
      if (!isValid()) {
        cell.invalid = true;
        errors++;
      } else {
        _removeNotesFromPeers(row, col, value);
        if (!completed && _isFilled()) {
          completed = true;
          completedCount++;
          _stopClock();
          unawaited(_finishScore());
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
    place(current.row, current.col, value, fromHint: true);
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

  /// A hint fills the selected cell, so it needs one that can be edited.
  bool get canHint {
    final current = selected;
    if (!hasGame || completed || current == null) return false;
    return !grid[current.row][current.col].fixed;
  }

  bool get clockRunning => _running;

  /// Counts one second of play. Public so tests can drive it without timers.
  void tick() {
    if (!_running) return;
    if (!hasGame || completed) {
      _stopClock();
      return;
    }
    elapsedSeconds++;
    if (elapsedSeconds % 10 == 0) unawaited(_save());
  }

  void _startClock() {
    if (_running || !hasGame || completed) return;
    _running = true;
    if (autoTick) {
      _timer?.cancel();
      _timer = Timer.periodic(tickInterval, (_) => tick());
    }
  }

  void _stopClock() {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  /// Stops counting time when the app leaves the foreground, so the recorded
  /// duration is playing time, not wall clock time.
  void onLifecycleChanged(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startClock();
      return;
    }
    _stopClock();
    if (hasGame && !completed) unawaited(_save());
  }

  Future<void> _finishScore() async {
    scores.add(
      Score(
        level: level.id,
        seconds: elapsedSeconds,
        errors: errors,
        hints: hints,
        finishedAt: DateTime.now(),
      ),
    );
    await _saveScores();
  }

  Future<void> _saveScores() async {
    final preferences = await SharedPreferences.getInstance();
    // Keep the history bounded.
    final recent = scores.length > 100
        ? scores.sublist(scores.length - 100)
        : scores;
    await preferences.setString(
      scoresKey,
      jsonEncode([for (final score in recent) score.toJson()]),
    );
  }

  static List<Score> _scoresFromJson(String? raw) {
    if (raw == null) return const <Score>[];
    try {
      // Older versions stored abandoned games too; keep only completed ones.
      return [
        for (final entry in jsonDecode(raw) as List)
          if ((entry as Map<String, Object?>)['completed'] != false)
            Score.fromJson(entry),
      ];
    } catch (_) {
      return const <Score>[];
    }
  }

  @override
  void dispose() {
    _stopClock();
    _lifecycle?.dispose();
    super.dispose();
  }

  Map<String, Object?> _stateJson() => {
    'grid': _boardToJson(grid),
    'solvedGrid': _boardToJson(solution),
    'originalGrid': _boardToJson(original),
    'errors': errors,
    'hints': hints,
    'elapsed': elapsedSeconds,
    'level': level.id,
  };

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(stateKey, jsonEncode(_stateJson()));
  }

  bool get hasSavedGame => _savedState != null;

  bool get canSaveForLater => hasGame && !completed;

  /// Puts the current game aside, leaving no game in progress.
  Future<void> saveForLater() async {
    if (!canSaveForLater) return;
    _stopClock();
    _savedState = jsonEncode(_stateJson());
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(savedStateKey, _savedState!);

    grid = emptyBoard();
    solution = emptyBoard();
    original = emptyBoard();
    selected = null;
    completed = false;
    errors = 0;
    hints = 0;
    elapsedSeconds = 0;
    needsLevel = false;
    notifyListeners();
    await _save();
  }

  /// Brings the saved game back into play; the slot is then empty.
  Future<void> resumeSaved() async {
    final saved = _savedState;
    if (saved == null) return;
    try {
      _applyState(jsonDecode(saved) as Map<String, Object?>);
    } catch (_) {
      _savedState = null;
      _askLevel();
      return;
    }
    _savedState = null;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(savedStateKey);
    needsLevel = false;
    notifyListeners();
    await _save();
    _startClock();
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
