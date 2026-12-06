/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 * Copyright (C) 2007 Jacques Bensimon (jacques@ipm.com)
 * Copyright (C) 2007 Joel Yarde (joel.yarde - gmail.com)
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

import 'dart:io';
import 'dart:math';

import 'enums.dart';
import 'log_item.dart';

/// The board containing all the memory structures and methods for solving or
/// generating sudoku puzzles.
class QQWing {
  static const String version = '1.3.4';

  static const String nl = '\n';

  static const int gridSize = 3;

  static const int rowColSecSize = gridSize * gridSize;

  static const int secGroupSize = rowColSecSize * gridSize;

  static const int boardSize = rowColSecSize * rowColSecSize;

  static const int possibilitySize = boardSize * rowColSecSize;

  /// The source of randomness. Pass a seeded [Random] for reproducible puzzles.
  final Random _random;

  /// The last round of solving
  int lastSolveRound = 0;

  /// The 81 integers that make up a sudoku puzzle. Givens are 1-9, unknowns
  /// are 0. Once initialized, this puzzle remains as is. The answer is worked
  /// out in "solution".
  final List<int> puzzle = List<int>.filled(boardSize, 0);

  /// The 81 integers that make up a sudoku puzzle. The solution is built here,
  /// after completion all will be 1-9.
  final List<int> solution = List<int>.filled(boardSize, 0);

  /// Recursion depth at which each of the numbers in the solution were placed.
  /// Useful for backing out solve branches that don't lead to a solution.
  final List<int> solutionRound = List<int>.filled(boardSize, 0);

  /// The 729 integers that make up a the possible values for a Sudoku puzzle.
  /// (9 possibilities for each of 81 squares). If possibilities[i] is zero,
  /// then the possibility could still be filled in according to the Sudoku
  /// rules. When a possibility is eliminated, possibilities[i] is assigned the
  /// round (recursion level) at which it was determined that it could not be a
  /// possibility.
  final List<int> possibilities = List<int>.filled(possibilitySize, 0);

  /// An array the size of the board (81) containing each of the numbers 0-n
  /// exactly once. This array may be shuffled so that operations that need to
  /// look at each cell can do so in a random order.
  final List<int> randomBoardArray = _fillIncrementing(List<int>.filled(boardSize, 0));

  /// An array with one element for each position (9), in some random order to
  /// be used when trying each position in turn during guesses.
  final List<int> randomPossibilityArray =
      _fillIncrementing(List<int>.filled(rowColSecSize, 0));

  /// Whether or not to record history
  bool recordHistory = false;

  /// Whether or not to print history as it happens
  bool logHistory = false;

  /// A list of moves used to solve the puzzle. This list contains all moves,
  /// even on solve branches that did not lead to a solution.
  final List<LogItem> solveHistory = <LogItem>[];

  /// A list of moves used to solve the puzzle. This list contains only the
  /// moves needed to solve the puzzle, but doesn't contain information about
  /// bad guesses.
  final List<LogItem> solveInstructions = <LogItem>[];

  /// The style with which to print puzzles and solutions
  PrintStyle printStyle = PrintStyle.readable;

  /// Create a new Sudoku board
  QQWing({Random? random}) : _random = random ?? Random();

  static List<int> _fillIncrementing(List<int> arr) {
    for (int i = 0; i < arr.length; i++) {
      arr[i] = i;
    }
    return arr;
  }

  static void _fill(List<int> arr, int value) {
    for (int i = 0; i < arr.length; i++) {
      arr[i] = value;
    }
  }

  /// Get the number of cells that are set in the puzzle (as opposed to figured
  /// out in the solution
  int getGivenCount() {
    int count = 0;
    for (int i = 0; i < boardSize; i++) {
      if (puzzle[i] != 0) count++;
    }
    return count;
  }

  /// Set the board to the given puzzle. The given puzzle must be an array of
  /// 81 integers.
  bool setPuzzle(List<int>? initPuzzle) {
    for (int i = 0; i < boardSize; i++) {
      puzzle[i] = (initPuzzle == null) ? 0 : initPuzzle[i];
    }
    return _reset();
  }

  /// Reset the board to its initial state with only the givens. This method
  /// clears any solution, resets statistics, and clears any history messages.
  bool _reset() {
    _fill(solution, 0);
    _fill(solutionRound, 0);
    _fill(possibilities, 0);
    solveHistory.clear();
    solveInstructions.clear();

    int round = 1;
    for (int position = 0; position < boardSize; position++) {
      if (puzzle[position] > 0) {
        int valIndex = puzzle[position] - 1;
        int valPos = getPossibilityIndex(valIndex, position);
        int value = puzzle[position];
        if (possibilities[valPos] != 0) return false;
        _mark(position, round, value);
        if (logHistory || recordHistory) {
          _addHistoryItem(LogItem(round, LogType.given, value, position));
        }
      }
    }

    return true;
  }

  /// Get the difficulty rating.
  Difficulty getDifficulty() {
    if (getGuessCount() > 0) return Difficulty.expert;
    if (getBoxLineReductionCount() > 0) return Difficulty.intermediate;
    if (getPointingPairTripleCount() > 0) return Difficulty.intermediate;
    if (getHiddenPairCount() > 0) return Difficulty.intermediate;
    if (getNakedPairCount() > 0) return Difficulty.intermediate;
    if (getHiddenSingleCount() > 0) return Difficulty.easy;
    if (getSingleCount() > 0) return Difficulty.simple;
    return Difficulty.unknown;
  }

  /// Get the difficulty rating.
  String getDifficultyAsString() => getDifficulty().getName();

  /// Get the number of cells for which the solution was determined because
  /// there was only one possible value for that cell.
  int getSingleCount() => _getLogCount(solveInstructions, LogType.single);

  /// Get the number of cells for which the solution was determined because
  /// that cell had the only possibility for some value in the row, column, or
  /// section.
  int getHiddenSingleCount() =>
      (_getLogCount(solveInstructions, LogType.hiddenSingleRow) +
          _getLogCount(solveInstructions, LogType.hiddenSingleColumn) +
          _getLogCount(solveInstructions, LogType.hiddenSingleSection));

  /// Get the number of naked pair reductions that were performed in solving
  /// this puzzle.
  int getNakedPairCount() =>
      (_getLogCount(solveInstructions, LogType.nakedPairRow) +
          _getLogCount(solveInstructions, LogType.nakedPairColumn) +
          _getLogCount(solveInstructions, LogType.nakedPairSection));

  /// Get the number of hidden pair reductions that were performed in solving
  /// this puzzle.
  int getHiddenPairCount() =>
      (_getLogCount(solveInstructions, LogType.hiddenPairRow) +
          _getLogCount(solveInstructions, LogType.hiddenPairColumn) +
          _getLogCount(solveInstructions, LogType.hiddenPairSection));

  /// Get the number of pointing pair/triple reductions that were performed in
  /// solving this puzzle.
  int getPointingPairTripleCount() =>
      (_getLogCount(solveInstructions, LogType.pointingPairTripleRow) +
          _getLogCount(solveInstructions, LogType.pointingPairTripleColumn));

  /// Get the number of box/line reductions that were performed in solving this
  /// puzzle.
  int getBoxLineReductionCount() =>
      (_getLogCount(solveInstructions, LogType.rowBox) +
          _getLogCount(solveInstructions, LogType.columnBox));

  /// Get the number lucky guesses in solving this puzzle.
  int getGuessCount() => _getLogCount(solveInstructions, LogType.guess);

  /// Get the number of backtracks (unlucky guesses) required when solving this
  /// puzzle.
  int getBacktrackCount() => _getLogCount(solveHistory, LogType.rollback);

  void _shuffleRandomArrays() {
    _shuffleArray(randomBoardArray, boardSize);
    _shuffleArray(randomPossibilityArray, rowColSecSize);
  }

  void _clearPuzzle() {
    // Clear any existing puzzle
    for (int i = 0; i < boardSize; i++) {
      puzzle[i] = 0;
    }
    _reset();
  }

  bool generatePuzzle() => generatePuzzleSymmetry(Symmetry.none);

  bool generatePuzzleSymmetry(Symmetry symmetry) {
    if (symmetry == Symmetry.random) symmetry = _getRandomSymmetry();

    // Don't record history while generating.
    bool recHistory = recordHistory;
    setRecordHistory(false);
    bool lHistory = logHistory;
    setLogHistory(false);

    _clearPuzzle();

    // Start by getting the randomness in order so that
    // each puzzle will be different from the last.
    _shuffleRandomArrays();

    // Now solve the puzzle the whole way. The solve
    // uses random algorithms, so we should have a
    // really randomly totally filled sudoku
    // Even when starting from an empty grid
    solve();

    if (symmetry == Symmetry.none) {
      // Rollback any square for which it is obvious that
      // the square doesn't contribute to a unique solution
      // (ie, squares that were filled by logic rather
      // than by guess)
      _rollbackNonGuesses();
    }

    // Record all marked squares as the puzzle so
    // that we can call countSolutions without losing it.
    for (int i = 0; i < boardSize; i++) {
      puzzle[i] = solution[i];
    }

    // Rerandomize everything so that we test squares
    // in a different order than they were added.
    _shuffleRandomArrays();

    // Remove one value at a time and see if
    // the puzzle still has only one solution.
    // If it does, leave it out the point because
    // it is not needed.
    for (int i = 0; i < boardSize; i++) {
      // check all the positions, but in shuffled order
      int position = randomBoardArray[i];
      if (puzzle[position] > 0) {
        int positionsym1 = -1;
        int positionsym2 = -1;
        int positionsym3 = -1;
        // The Java switch falls through from ROTATE90 to ROTATE180.
        if (symmetry == Symmetry.rotate90) {
          positionsym2 = rowColumnToCell(
              rowColSecSize - 1 - cellToColumn(position), cellToRow(position));
          positionsym3 = rowColumnToCell(
              cellToColumn(position), rowColSecSize - 1 - cellToRow(position));
          positionsym1 = rowColumnToCell(rowColSecSize - 1 - cellToRow(position),
              rowColSecSize - 1 - cellToColumn(position));
        } else if (symmetry == Symmetry.rotate180) {
          positionsym1 = rowColumnToCell(rowColSecSize - 1 - cellToRow(position),
              rowColSecSize - 1 - cellToColumn(position));
        } else if (symmetry == Symmetry.mirror) {
          positionsym1 = rowColumnToCell(
              cellToRow(position), rowColSecSize - 1 - cellToColumn(position));
        } else if (symmetry == Symmetry.flip) {
          positionsym1 = rowColumnToCell(
              rowColSecSize - 1 - cellToRow(position), cellToColumn(position));
        }
        // try backing out the value and
        // counting solutions to the puzzle
        int savedValue = puzzle[position];
        puzzle[position] = 0;
        int savedSym1 = 0;
        if (positionsym1 >= 0) {
          savedSym1 = puzzle[positionsym1];
          puzzle[positionsym1] = 0;
        }
        int savedSym2 = 0;
        if (positionsym2 >= 0) {
          savedSym2 = puzzle[positionsym2];
          puzzle[positionsym2] = 0;
        }
        int savedSym3 = 0;
        if (positionsym3 >= 0) {
          savedSym3 = puzzle[positionsym3];
          puzzle[positionsym3] = 0;
        }
        _reset();
        if (_countSolutionsRounds(2, true) > 1) {
          // Put it back in, it is needed
          puzzle[position] = savedValue;
          if (positionsym1 >= 0 && savedSym1 != 0) {
            puzzle[positionsym1] = savedSym1;
          }
          if (positionsym2 >= 0 && savedSym2 != 0) {
            puzzle[positionsym2] = savedSym2;
          }
          if (positionsym3 >= 0 && savedSym3 != 0) {
            puzzle[positionsym3] = savedSym3;
          }
        }
      }
    }

    // Clear all solution info, leaving just the puzzle.
    _reset();

    // Restore recording history.
    setRecordHistory(recHistory);
    setLogHistory(lHistory);

    return true;
  }

  void _rollbackNonGuesses() {
    // Guesses are odd rounds
    // Non-guesses are even rounds
    for (int i = 2; i <= lastSolveRound; i += 2) {
      _rollbackRound(i);
    }
  }

  void setPrintStyle(PrintStyle ps) {
    printStyle = ps;
  }

  void setRecordHistory(bool recHistory) {
    recordHistory = recHistory;
  }

  void setLogHistory(bool logHist) {
    logHistory = logHist;
  }

  void _addHistoryItem(LogItem l) {
    if (logHistory) {
      stdout.write(l);
      stdout.write(nl);
    }
    if (recordHistory) {
      solveHistory.add(l);
      solveInstructions.add(l);
    }
  }

  String _historyToString(List<LogItem> v) {
    final sb = StringBuffer();
    if (!recordHistory) {
      sb.write('History was not recorded.');
      sb.write(nl);
      if (printStyle == PrintStyle.csv) {
        sb.write(' -- ');
        sb.write(nl);
      } else {
        sb.write(nl);
      }
    }
    for (int i = 0; i < v.length; i++) {
      sb.write(i + 1);
      sb.write('. ');
      sb.write(nl);
      sb.write(v[i]);
      if (printStyle == PrintStyle.csv) {
        sb.write(' -- ');
        sb.write(nl);
      } else {
        sb.write(nl);
      }
    }
    if (printStyle == PrintStyle.csv) {
      sb.write(',');
      sb.write(nl);
    } else {
      sb.write(nl);
    }
    return sb.toString();
  }

  void printSolveInstructions() {
    stdout.write(getSolveInstructionsString());
  }

  String getSolveInstructionsString() {
    if (isSolved()) {
      return _historyToString(solveInstructions);
    } else {
      return 'No solve instructions - Puzzle is not possible to solve.';
    }
  }

  List<LogItem> getSolveInstructions() {
    if (isSolved()) {
      return List<LogItem>.unmodifiable(solveInstructions);
    } else {
      return const <LogItem>[];
    }
  }

  void printSolveHistory() {
    stdout.write(getSolveHistoryString());
  }

  String getSolveHistoryString() => _historyToString(solveHistory);

  List<LogItem> getSolveHistory() =>
      List<LogItem>.unmodifiable(solveHistory);

  bool solve() {
    _reset();
    _shuffleRandomArrays();
    return _solve(2);
  }

  bool _solve(int round) {
    lastSolveRound = round;

    while (_singleSolveMove(round)) {
      if (isSolved()) return true;
      if (_isImpossible()) return false;
    }

    int nextGuessRound = round + 1;
    int nextRound = round + 2;
    for (int guessNumber = 0; _guess(nextGuessRound, guessNumber); guessNumber++) {
      if (_isImpossible() || !_solve(nextRound)) {
        _rollbackRound(nextRound);
        _rollbackRound(nextGuessRound);
      } else {
        return true;
      }
    }
    return false;
  }

  /// return true if the puzzle has a solution
  /// and only a single solution
  bool hasUniqueSolution() => countSolutionsLimited() == 1;

  /// Count the number of solutions to the puzzle
  int countSolutions() => _countSolutions(false);

  /// Count the number of solutions to the puzzle
  /// but return two any time there are two or
  /// more solutions.  This method will run much
  /// falter than countSolutions() when there
  /// are many possible solutions and can be used
  /// when you are interested in knowing if the
  /// puzzle has zero, one, or multiple solutions.
  int countSolutionsLimited() => _countSolutions(true);

  int _countSolutions(bool limitToTwo) {
    // Don't record history while generating.
    bool recHistory = recordHistory;
    setRecordHistory(false);
    bool lHistory = logHistory;
    setLogHistory(false);

    _reset();
    int solutionCount = _countSolutionsRounds(2, limitToTwo);

    // Restore recording history.
    setRecordHistory(recHistory);
    setLogHistory(lHistory);

    return solutionCount;
  }

  int _countSolutionsRounds(int round, bool limitToTwo) {
    while (_singleSolveMove(round)) {
      if (isSolved()) {
        _rollbackRound(round);
        return 1;
      }
      if (_isImpossible()) {
        _rollbackRound(round);
        return 0;
      }
    }

    int solutions = 0;
    int nextRound = round + 1;
    for (int guessNumber = 0; _guess(nextRound, guessNumber); guessNumber++) {
      solutions += _countSolutionsRounds(nextRound, limitToTwo);
      if (limitToTwo && solutions >= 2) {
        _rollbackRound(round);
        return solutions;
      }
    }
    _rollbackRound(round);
    return solutions;
  }

  void _rollbackRound(int round) {
    if (logHistory || recordHistory) {
      _addHistoryItem(LogItem(round, LogType.rollback));
    }
    for (int i = 0; i < boardSize; i++) {
      if (solutionRound[i] == round) {
        solutionRound[i] = 0;
        solution[i] = 0;
      }
    }
    for (int i = 0; i < possibilitySize; i++) {
      if (possibilities[i] == round) {
        possibilities[i] = 0;
      }
    }
    while (solveInstructions.isNotEmpty &&
        solveInstructions.last.getRound() == round) {
      solveInstructions.removeLast();
    }
  }

  bool isSolved() {
    for (int i = 0; i < boardSize; i++) {
      if (solution[i] == 0) {
        return false;
      }
    }
    return true;
  }

  bool _isImpossible() {
    for (int position = 0; position < boardSize; position++) {
      if (solution[position] == 0) {
        int count = 0;
        for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) count++;
        }
        if (count == 0) {
          return true;
        }
      }
    }
    return false;
  }

  int _findPositionWithFewestPossibilities() {
    int minPossibilities = 10;
    int bestPosition = 0;
    for (int i = 0; i < boardSize; i++) {
      int position = randomBoardArray[i];
      if (solution[position] == 0) {
        int count = 0;
        for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) count++;
        }
        if (count < minPossibilities) {
          minPossibilities = count;
          bestPosition = position;
        }
      }
    }
    return bestPosition;
  }

  bool _guess(int round, int guessNumber) {
    int localGuessCount = 0;
    int position = _findPositionWithFewestPossibilities();
    for (int i = 0; i < rowColSecSize; i++) {
      int valIndex = randomPossibilityArray[i];
      int valPos = getPossibilityIndex(valIndex, position);
      if (possibilities[valPos] == 0) {
        if (localGuessCount == guessNumber) {
          int value = valIndex + 1;
          if (logHistory || recordHistory) {
            _addHistoryItem(LogItem(round, LogType.guess, value, position));
          }
          _mark(position, round, value);
          return true;
        }
        localGuessCount++;
      }
    }
    return false;
  }

  bool _singleSolveMove(int round) {
    if (_onlyPossibilityForCell(round)) return true;
    if (_onlyValueInSection(round)) return true;
    if (_onlyValueInRow(round)) return true;
    if (_onlyValueInColumn(round)) return true;
    if (_handleNakedPairs(round)) return true;
    if (_pointingRowReduction(round)) return true;
    if (_pointingColumnReduction(round)) return true;
    if (_rowBoxReduction(round)) return true;
    if (_colBoxReduction(round)) return true;
    if (_hiddenPairInRow(round)) return true;
    if (_hiddenPairInColumn(round)) return true;
    if (_hiddenPairInSection(round)) return true;
    return false;
  }

  bool _colBoxReduction(int round) {
    for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      for (int col = 0; col < rowColSecSize; col++) {
        int colStart = columnToFirstCell(col);
        bool inOneBox = true;
        int colBox = -1;
        for (int i = 0; i < gridSize; i++) {
          for (int j = 0; j < gridSize; j++) {
            int row = i * gridSize + j;
            int position = rowColumnToCell(row, col);
            int valPos = getPossibilityIndex(valIndex, position);
            if (possibilities[valPos] == 0) {
              if (colBox == -1 || colBox == i) {
                colBox = i;
              } else {
                inOneBox = false;
              }
            }
          }
        }
        if (inOneBox && colBox != -1) {
          bool doneSomething = false;
          int row = gridSize * colBox;
          int secStart = cellToSectionStartCell(rowColumnToCell(row, col));
          int secStartRow = cellToRow(secStart);
          int secStartCol = cellToColumn(secStart);
          for (int i = 0; i < gridSize; i++) {
            for (int j = 0; j < gridSize; j++) {
              int row2 = secStartRow + i;
              int col2 = secStartCol + j;
              int position = rowColumnToCell(row2, col2);
              int valPos = getPossibilityIndex(valIndex, position);
              if (col != col2 && possibilities[valPos] == 0) {
                possibilities[valPos] = round;
                doneSomething = true;
              }
            }
          }
          if (doneSomething) {
            if (logHistory || recordHistory) {
              _addHistoryItem(
                  LogItem(round, LogType.columnBox, valIndex + 1, colStart));
            }
            return true;
          }
        }
      }
    }
    return false;
  }

  bool _rowBoxReduction(int round) {
    for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      for (int row = 0; row < rowColSecSize; row++) {
        int rowStart = rowToFirstCell(row);
        bool inOneBox = true;
        int rowBox = -1;
        for (int i = 0; i < gridSize; i++) {
          for (int j = 0; j < gridSize; j++) {
            int column = i * gridSize + j;
            int position = rowColumnToCell(row, column);
            int valPos = getPossibilityIndex(valIndex, position);
            if (possibilities[valPos] == 0) {
              if (rowBox == -1 || rowBox == i) {
                rowBox = i;
              } else {
                inOneBox = false;
              }
            }
          }
        }
        if (inOneBox && rowBox != -1) {
          bool doneSomething = false;
          int column = gridSize * rowBox;
          int secStart = cellToSectionStartCell(rowColumnToCell(row, column));
          int secStartRow = cellToRow(secStart);
          int secStartCol = cellToColumn(secStart);
          for (int i = 0; i < gridSize; i++) {
            for (int j = 0; j < gridSize; j++) {
              int row2 = secStartRow + i;
              int col2 = secStartCol + j;
              int position = rowColumnToCell(row2, col2);
              int valPos = getPossibilityIndex(valIndex, position);
              if (row != row2 && possibilities[valPos] == 0) {
                possibilities[valPos] = round;
                doneSomething = true;
              }
            }
          }
          if (doneSomething) {
            if (logHistory || recordHistory) {
              _addHistoryItem(
                  LogItem(round, LogType.rowBox, valIndex + 1, rowStart));
            }
            return true;
          }
        }
      }
    }
    return false;
  }

  bool _pointingRowReduction(int round) {
    for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      for (int section = 0; section < rowColSecSize; section++) {
        int secStart = sectionToFirstCell(section);
        bool inOneRow = true;
        int boxRow = -1;
        for (int j = 0; j < gridSize; j++) {
          for (int i = 0; i < gridSize; i++) {
            int secVal = secStart + i + (rowColSecSize * j);
            int valPos = getPossibilityIndex(valIndex, secVal);
            if (possibilities[valPos] == 0) {
              if (boxRow == -1 || boxRow == j) {
                boxRow = j;
              } else {
                inOneRow = false;
              }
            }
          }
        }
        if (inOneRow && boxRow != -1) {
          bool doneSomething = false;
          int row = cellToRow(secStart) + boxRow;
          int rowStart = rowToFirstCell(row);

          for (int i = 0; i < rowColSecSize; i++) {
            int position = rowStart + i;
            int section2 = cellToSection(position);
            int valPos = getPossibilityIndex(valIndex, position);
            if (section != section2 && possibilities[valPos] == 0) {
              possibilities[valPos] = round;
              doneSomething = true;
            }
          }
          if (doneSomething) {
            if (logHistory || recordHistory) {
              _addHistoryItem(LogItem(
                  round, LogType.pointingPairTripleRow, valIndex + 1, rowStart));
            }
            return true;
          }
        }
      }
    }
    return false;
  }

  bool _pointingColumnReduction(int round) {
    for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      for (int section = 0; section < rowColSecSize; section++) {
        int secStart = sectionToFirstCell(section);
        bool inOneCol = true;
        int boxCol = -1;
        for (int i = 0; i < gridSize; i++) {
          for (int j = 0; j < gridSize; j++) {
            int secVal = secStart + i + (rowColSecSize * j);
            int valPos = getPossibilityIndex(valIndex, secVal);
            if (possibilities[valPos] == 0) {
              if (boxCol == -1 || boxCol == i) {
                boxCol = i;
              } else {
                inOneCol = false;
              }
            }
          }
        }
        if (inOneCol && boxCol != -1) {
          bool doneSomething = false;
          int col = cellToColumn(secStart) + boxCol;
          int colStart = columnToFirstCell(col);

          for (int i = 0; i < rowColSecSize; i++) {
            int position = colStart + (rowColSecSize * i);
            int section2 = cellToSection(position);
            int valPos = getPossibilityIndex(valIndex, position);
            if (section != section2 && possibilities[valPos] == 0) {
              possibilities[valPos] = round;
              doneSomething = true;
            }
          }
          if (doneSomething) {
            if (logHistory || recordHistory) {
              _addHistoryItem(LogItem(round, LogType.pointingPairTripleColumn,
                  valIndex + 1, colStart));
            }
            return true;
          }
        }
      }
    }
    return false;
  }

  int _countPossibilities(int position) {
    int count = 0;
    for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      int valPos = getPossibilityIndex(valIndex, position);
      if (possibilities[valPos] == 0) count++;
    }
    return count;
  }

  bool _arePossibilitiesSame(int position1, int position2) {
    for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      int valPos1 = getPossibilityIndex(valIndex, position1);
      int valPos2 = getPossibilityIndex(valIndex, position2);
      if ((possibilities[valPos1] == 0 || possibilities[valPos2] == 0) &&
          (possibilities[valPos1] != 0 || possibilities[valPos2] != 0)) {
        return false;
      }
    }
    return true;
  }

  bool _removePossibilitiesInOneFromTwo(
      int position1, int position2, int round) {
    bool doneSomething = false;
    for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      int valPos1 = getPossibilityIndex(valIndex, position1);
      int valPos2 = getPossibilityIndex(valIndex, position2);
      if (possibilities[valPos1] == 0 && possibilities[valPos2] == 0) {
        possibilities[valPos2] = round;
        doneSomething = true;
      }
    }
    return doneSomething;
  }

  bool _hiddenPairInColumn(int round) {
    for (int column = 0; column < rowColSecSize; column++) {
      for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
        int r1 = -1;
        int r2 = -1;
        int valCount = 0;
        for (int row = 0; row < rowColSecSize; row++) {
          int position = rowColumnToCell(row, column);
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) {
            if (r1 == -1 || r1 == row) {
              r1 = row;
            } else if (r2 == -1 || r2 == row) {
              r2 = row;
            }
            valCount++;
          }
        }
        if (valCount == 2) {
          for (int valIndex2 = valIndex + 1;
              valIndex2 < rowColSecSize;
              valIndex2++) {
            int r3 = -1;
            int r4 = -1;
            int valCount2 = 0;
            for (int row = 0; row < rowColSecSize; row++) {
              int position = rowColumnToCell(row, column);
              int valPos = getPossibilityIndex(valIndex2, position);
              if (possibilities[valPos] == 0) {
                if (r3 == -1 || r3 == row) {
                  r3 = row;
                } else if (r4 == -1 || r4 == row) {
                  r4 = row;
                }
                valCount2++;
              }
            }
            if (valCount2 == 2 && r1 == r3 && r2 == r4) {
              bool doneSomething = false;
              for (int valIndex3 = 0; valIndex3 < rowColSecSize; valIndex3++) {
                if (valIndex3 != valIndex && valIndex3 != valIndex2) {
                  int position1 = rowColumnToCell(r1, column);
                  int position2 = rowColumnToCell(r2, column);
                  int valPos1 = getPossibilityIndex(valIndex3, position1);
                  int valPos2 = getPossibilityIndex(valIndex3, position2);
                  if (possibilities[valPos1] == 0) {
                    possibilities[valPos1] = round;
                    doneSomething = true;
                  }
                  if (possibilities[valPos2] == 0) {
                    possibilities[valPos2] = round;
                    doneSomething = true;
                  }
                }
              }
              if (doneSomething) {
                if (logHistory || recordHistory) {
                  _addHistoryItem(LogItem(round, LogType.hiddenPairColumn,
                      valIndex + 1, rowColumnToCell(r1, column)));
                }
                return true;
              }
            }
          }
        }
      }
    }
    return false;
  }

  bool _hiddenPairInSection(int round) {
    for (int section = 0; section < rowColSecSize; section++) {
      for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
        int si1 = -1;
        int si2 = -1;
        int valCount = 0;
        for (int secInd = 0; secInd < rowColSecSize; secInd++) {
          int position = sectionToCell(section, secInd);
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) {
            if (si1 == -1 || si1 == secInd) {
              si1 = secInd;
            } else if (si2 == -1 || si2 == secInd) {
              si2 = secInd;
            }
            valCount++;
          }
        }
        if (valCount == 2) {
          for (int valIndex2 = valIndex + 1;
              valIndex2 < rowColSecSize;
              valIndex2++) {
            int si3 = -1;
            int si4 = -1;
            int valCount2 = 0;
            for (int secInd = 0; secInd < rowColSecSize; secInd++) {
              int position = sectionToCell(section, secInd);
              int valPos = getPossibilityIndex(valIndex2, position);
              if (possibilities[valPos] == 0) {
                if (si3 == -1 || si3 == secInd) {
                  si3 = secInd;
                } else if (si4 == -1 || si4 == secInd) {
                  si4 = secInd;
                }
                valCount2++;
              }
            }
            if (valCount2 == 2 && si1 == si3 && si2 == si4) {
              bool doneSomething = false;
              for (int valIndex3 = 0; valIndex3 < rowColSecSize; valIndex3++) {
                if (valIndex3 != valIndex && valIndex3 != valIndex2) {
                  int position1 = sectionToCell(section, si1);
                  int position2 = sectionToCell(section, si2);
                  int valPos1 = getPossibilityIndex(valIndex3, position1);
                  int valPos2 = getPossibilityIndex(valIndex3, position2);
                  if (possibilities[valPos1] == 0) {
                    possibilities[valPos1] = round;
                    doneSomething = true;
                  }
                  if (possibilities[valPos2] == 0) {
                    possibilities[valPos2] = round;
                    doneSomething = true;
                  }
                }
              }
              if (doneSomething) {
                if (logHistory || recordHistory) {
                  _addHistoryItem(LogItem(round, LogType.hiddenPairSection,
                      valIndex + 1, sectionToCell(section, si1)));
                }
                return true;
              }
            }
          }
        }
      }
    }
    return false;
  }

  bool _hiddenPairInRow(int round) {
    for (int row = 0; row < rowColSecSize; row++) {
      for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
        int c1 = -1;
        int c2 = -1;
        int valCount = 0;
        for (int column = 0; column < rowColSecSize; column++) {
          int position = rowColumnToCell(row, column);
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) {
            if (c1 == -1 || c1 == column) {
              c1 = column;
            } else if (c2 == -1 || c2 == column) {
              c2 = column;
            }
            valCount++;
          }
        }
        if (valCount == 2) {
          for (int valIndex2 = valIndex + 1;
              valIndex2 < rowColSecSize;
              valIndex2++) {
            int c3 = -1;
            int c4 = -1;
            int valCount2 = 0;
            for (int column = 0; column < rowColSecSize; column++) {
              int position = rowColumnToCell(row, column);
              int valPos = getPossibilityIndex(valIndex2, position);
              if (possibilities[valPos] == 0) {
                if (c3 == -1 || c3 == column) {
                  c3 = column;
                } else if (c4 == -1 || c4 == column) {
                  c4 = column;
                }
                valCount2++;
              }
            }
            if (valCount2 == 2 && c1 == c3 && c2 == c4) {
              bool doneSomething = false;
              for (int valIndex3 = 0; valIndex3 < rowColSecSize; valIndex3++) {
                if (valIndex3 != valIndex && valIndex3 != valIndex2) {
                  int position1 = rowColumnToCell(row, c1);
                  int position2 = rowColumnToCell(row, c2);
                  int valPos1 = getPossibilityIndex(valIndex3, position1);
                  int valPos2 = getPossibilityIndex(valIndex3, position2);
                  if (possibilities[valPos1] == 0) {
                    possibilities[valPos1] = round;
                    doneSomething = true;
                  }
                  if (possibilities[valPos2] == 0) {
                    possibilities[valPos2] = round;
                    doneSomething = true;
                  }
                }
              }
              if (doneSomething) {
                if (logHistory || recordHistory) {
                  _addHistoryItem(LogItem(round, LogType.hiddenPairRow,
                      valIndex + 1, rowColumnToCell(row, c1)));
                }
                return true;
              }
            }
          }
        }
      }
    }
    return false;
  }

  bool _handleNakedPairs(int round) {
    for (int position = 0; position < boardSize; position++) {
      int possibilities = _countPossibilities(position);
      if (possibilities == 2) {
        int row = cellToRow(position);
        int column = cellToColumn(position);
        int section = cellToSectionStartCell(position);
        for (int position2 = position; position2 < boardSize; position2++) {
          if (position != position2) {
            int possibilities2 = _countPossibilities(position2);
            if (possibilities2 == 2 &&
                _arePossibilitiesSame(position, position2)) {
              if (row == cellToRow(position2)) {
                bool doneSomething = false;
                for (int column2 = 0; column2 < rowColSecSize; column2++) {
                  int position3 = rowColumnToCell(row, column2);
                  if (position3 != position &&
                      position3 != position2 &&
                      _removePossibilitiesInOneFromTwo(
                          position, position3, round)) {
                    doneSomething = true;
                  }
                }
                if (doneSomething) {
                  if (logHistory || recordHistory) {
                    _addHistoryItem(
                        LogItem(round, LogType.nakedPairRow, 0, position));
                  }
                  return true;
                }
              }
              if (column == cellToColumn(position2)) {
                bool doneSomething = false;
                for (int row2 = 0; row2 < rowColSecSize; row2++) {
                  int position3 = rowColumnToCell(row2, column);
                  if (position3 != position &&
                      position3 != position2 &&
                      _removePossibilitiesInOneFromTwo(
                          position, position3, round)) {
                    doneSomething = true;
                  }
                }
                if (doneSomething) {
                  if (logHistory || recordHistory) {
                    _addHistoryItem(
                        LogItem(round, LogType.nakedPairColumn, 0, position));
                  }
                  return true;
                }
              }
              if (section == cellToSectionStartCell(position2)) {
                bool doneSomething = false;
                int secStart = cellToSectionStartCell(position);
                for (int i = 0; i < 3; i++) {
                  for (int j = 0; j < 3; j++) {
                    int position3 = secStart + i + (rowColSecSize * j);
                    if (position3 != position &&
                        position3 != position2 &&
                        _removePossibilitiesInOneFromTwo(
                            position, position3, round)) {
                      doneSomething = true;
                    }
                  }
                }
                if (doneSomething) {
                  if (logHistory || recordHistory) {
                    _addHistoryItem(
                        LogItem(round, LogType.nakedPairSection, 0, position));
                  }
                  return true;
                }
              }
            }
          }
        }
      }
    }
    return false;
  }

  /// Mark exactly one cell which is the only possible value for some row, if
  /// such a cell exists. This method will look in a row for a possibility that
  /// is only listed for one cell. This type of cell is often called a
  /// "hidden single"
  bool _onlyValueInRow(int round) {
    for (int row = 0; row < rowColSecSize; row++) {
      for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
        int count = 0;
        int lastPosition = 0;
        for (int col = 0; col < rowColSecSize; col++) {
          int position = (row * rowColSecSize) + col;
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) {
            count++;
            lastPosition = position;
          }
        }
        if (count == 1) {
          int value = valIndex + 1;
          if (logHistory || recordHistory) {
            _addHistoryItem(
                LogItem(round, LogType.hiddenSingleRow, value, lastPosition));
          }
          _mark(lastPosition, round, value);
          return true;
        }
      }
    }
    return false;
  }

  /// Mark exactly one cell which is the only possible value for some column,
  /// if such a cell exists. This method will look in a column for a
  /// possibility that is only listed for one cell. This type of cell is often
  /// called a "hidden single"
  bool _onlyValueInColumn(int round) {
    for (int col = 0; col < rowColSecSize; col++) {
      for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
        int count = 0;
        int lastPosition = 0;
        for (int row = 0; row < rowColSecSize; row++) {
          int position = rowColumnToCell(row, col);
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) {
            count++;
            lastPosition = position;
          }
        }
        if (count == 1) {
          int value = valIndex + 1;
          if (logHistory || recordHistory) {
            _addHistoryItem(LogItem(
                round, LogType.hiddenSingleColumn, value, lastPosition));
          }
          _mark(lastPosition, round, value);
          return true;
        }
      }
    }
    return false;
  }

  /// Mark exactly one cell which is the only possible value for some section,
  /// if such a cell exists. This method will look in a section for a
  /// possibility that is only listed for one cell. This type of cell is often
  /// called a "hidden single"
  bool _onlyValueInSection(int round) {
    for (int sec = 0; sec < rowColSecSize; sec++) {
      int secPos = sectionToFirstCell(sec);
      for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
        int count = 0;
        int lastPosition = 0;
        for (int i = 0; i < gridSize; i++) {
          for (int j = 0; j < gridSize; j++) {
            int position = secPos + i + rowColSecSize * j;
            int valPos = getPossibilityIndex(valIndex, position);
            if (possibilities[valPos] == 0) {
              count++;
              lastPosition = position;
            }
          }
        }
        if (count == 1) {
          int value = valIndex + 1;
          if (logHistory || recordHistory) {
            _addHistoryItem(LogItem(
                round, LogType.hiddenSingleSection, value, lastPosition));
          }
          _mark(lastPosition, round, value);
          return true;
        }
      }
    }
    return false;
  }

  /// Mark exactly one cell that has a single possibility, if such a cell
  /// exists. This method will look for a cell that has only one possibility.
  /// This type of cell is often called a "single"
  bool _onlyPossibilityForCell(int round) {
    for (int position = 0; position < boardSize; position++) {
      if (solution[position] == 0) {
        int count = 0;
        int lastValue = 0;
        for (int valIndex = 0; valIndex < rowColSecSize; valIndex++) {
          int valPos = getPossibilityIndex(valIndex, position);
          if (possibilities[valPos] == 0) {
            count++;
            lastValue = valIndex + 1;
          }
        }
        if (count == 1) {
          _mark(position, round, lastValue);
          if (logHistory || recordHistory) {
            _addHistoryItem(
                LogItem(round, LogType.single, lastValue, position));
          }
          return true;
        }
      }
    }
    return false;
  }

  /// Mark the given value at the given position. Go through the row, column,
  /// and section for the position and remove the value from the possibilities.
  ///
  /// [position] Position into the board (0-80)
  /// [round] Round to mark for rollback purposes
  /// [value] The value to go in the square at the given position
  void _mark(int position, int round, int value) {
    if (solution[position] != 0) {
      throw ArgumentError('Marking position that already has been marked.');
    }
    if (solutionRound[position] != 0) {
      throw ArgumentError('Marking position that was marked another round.');
    }
    int valIndex = value - 1;
    solution[position] = value;

    int possInd = getPossibilityIndex(valIndex, position);
    if (possibilities[possInd] != 0) {
      throw ArgumentError('Marking impossible position.');
    }

    // Take this value out of the possibilities for everything in the row
    solutionRound[position] = round;
    int rowStart = cellToRow(position) * rowColSecSize;
    for (int col = 0; col < rowColSecSize; col++) {
      int rowVal = rowStart + col;
      int valPos = getPossibilityIndex(valIndex, rowVal);
      if (possibilities[valPos] == 0) {
        possibilities[valPos] = round;
      }
    }

    // Take this value out of the possibilities for everything in the column
    int colStart = cellToColumn(position);
    for (int i = 0; i < rowColSecSize; i++) {
      int colVal = colStart + (rowColSecSize * i);
      int valPos = getPossibilityIndex(valIndex, colVal);
      if (possibilities[valPos] == 0) {
        possibilities[valPos] = round;
      }
    }

    // Take this value out of the possibilities for everything in section
    int secStart = cellToSectionStartCell(position);
    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        int secVal = secStart + i + (rowColSecSize * j);
        int valPos = getPossibilityIndex(valIndex, secVal);
        if (possibilities[valPos] == 0) {
          possibilities[valPos] = round;
        }
      }
    }

    // This position itself is determined, it should have possibilities.
    for (valIndex = 0; valIndex < rowColSecSize; valIndex++) {
      int valPos = getPossibilityIndex(valIndex, position);
      if (possibilities[valPos] == 0) {
        possibilities[valPos] = round;
      }
    }
  }

  /// print the given [boardSize]d array of ints as a sudoku puzzle. Use print
  /// options from member variables.
  String _puzzleToString(List<int> sudoku) {
    final sb = StringBuffer();
    for (int i = 0; i < boardSize; i++) {
      if (printStyle == PrintStyle.readable) {
        sb.write(' ');
      }
      if (sudoku[i] == 0) {
        sb.write('.');
      } else {
        sb.write(sudoku[i]);
      }
      if (i == boardSize - 1) {
        if (printStyle == PrintStyle.csv) {
          sb.write(',');
        } else {
          sb.write(nl);
        }
        if (printStyle == PrintStyle.readable ||
            printStyle == PrintStyle.compact) {
          sb.write(nl);
        }
      } else if (i % rowColSecSize == rowColSecSize - 1) {
        if (printStyle == PrintStyle.readable ||
            printStyle == PrintStyle.compact) {
          sb.write(nl);
        }
        if (i % secGroupSize == secGroupSize - 1) {
          if (printStyle == PrintStyle.readable) {
            sb.write('-------|-------|-------');
            sb.write(nl);
          }
        }
      } else if (i % gridSize == gridSize - 1) {
        if (printStyle == PrintStyle.readable) {
          sb.write(' |');
        }
      }
    }
    return sb.toString();
  }

  /// Print the sudoku puzzle.
  void printPuzzle() {
    stdout.write(getPuzzleString());
  }

  String getPuzzleString() => _puzzleToString(puzzle);

  List<int> getPuzzle() => List<int>.of(puzzle);

  /// Print the sudoku solution.
  void printSolution() {
    stdout.write(getSolutionString());
  }

  String getSolutionString() => _puzzleToString(solution);

  List<int> getSolution() => List<int>.of(solution);

  /// Given a vector of LogItems, determine how many log items in the vector
  /// are of the specified type.
  int _getLogCount(List<LogItem> v, LogType type) {
    int count = 0;
    for (int i = 0; i < v.length; i++) {
      if (v[i].getType() == type) count++;
    }
    return count;
  }

  /// Shuffle the values in an array of integers.
  void _shuffleArray(List<int> array, int size) {
    for (int i = 0; i < size; i++) {
      int tailSize = size - i;
      int randTailPos = _random.nextInt(tailSize) + i;
      int temp = array[i];
      array[i] = array[randTailPos];
      array[randTailPos] = temp;
    }
  }

  static const List<Symmetry> _symmetries = <Symmetry>[
    Symmetry.rotate90,
    Symmetry.rotate180,
    Symmetry.mirror,
    Symmetry.flip,
  ];

  Symmetry _getRandomSymmetry() =>
      _symmetries[_random.nextInt(_symmetries.length)];

  /// Given the index of a cell (0-80) calculate the column (0-8) in which that
  /// cell resides.
  static int cellToColumn(int cell) => cell % rowColSecSize;

  /// Given the index of a cell (0-80) calculate the row (0-8) in which it
  /// resides.
  static int cellToRow(int cell) => cell ~/ rowColSecSize;

  /// Given the index of a cell (0-80) calculate the section (0-8) in which it
  /// resides.
  static int cellToSection(int cell) =>
      ((cell ~/ secGroupSize * gridSize) + (cellToColumn(cell) ~/ gridSize));

  /// Given the index of a cell (0-80) calculate the cell (0-80) that is the
  /// upper left start cell of that section.
  static int cellToSectionStartCell(int cell) =>
      ((cell ~/ secGroupSize * secGroupSize) +
          (cellToColumn(cell) ~/ gridSize * gridSize));

  /// Given a row (0-8) calculate the first cell (0-80) of that row.
  static int rowToFirstCell(int row) => 9 * row;

  /// Given a column (0-8) calculate the first cell (0-80) of that column.
  static int columnToFirstCell(int column) => column;

  /// Given a section (0-8) calculate the first cell (0-80) of that section.
  static int sectionToFirstCell(int section) =>
      ((section % gridSize * gridSize) + (section ~/ gridSize * secGroupSize));

  /// Given a value for a cell (0-8) and a cell number (0-80) calculate the
  /// offset into the possibility array (0-728).
  static int getPossibilityIndex(int valueIndex, int cell) =>
      valueIndex + (rowColSecSize * cell);

  /// Given a row (0-8) and a column (0-8) calculate the cell (0-80).
  static int rowColumnToCell(int row, int column) =>
      (row * rowColSecSize) + column;

  /// Given a section (0-8) and an offset into that section (0-8) calculate the
  /// cell (0-80)
  static int sectionToCell(int section, int offset) =>
      (sectionToFirstCell(section) +
          ((offset ~/ gridSize) * rowColSecSize) +
          (offset % gridSize));
}
