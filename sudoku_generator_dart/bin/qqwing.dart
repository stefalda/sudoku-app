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

import 'dart:convert';
import 'dart:io';

import 'package:qqwing/qqwing.dart';

const String nl = '\n';

class _Options {
  bool printPuzzle = false;
  bool printSolution = false;
  bool printHistory = false;
  bool printInstructions = false;
  bool timer = false;
  bool countSolutions = false;
  Action action = Action.none;
  bool logHistory = false;
  PrintStyle printStyle = PrintStyle.readable;
  int numberToGenerate = 1;
  bool printStats = false;
  Difficulty difficulty = Difficulty.unknown;
  Symmetry symmetry = Symmetry.none;
}

Future<void> main(List<String> argv) async {
  final int applicationStartTime = DateTime.now().microsecondsSinceEpoch;
  final opts = _Options();

  for (int i = 0; i < argv.length; i++) {
    final String arg = argv[i];
    if (arg == '--puzzle') {
      opts.printPuzzle = true;
    } else if (arg == '--nopuzzle') {
      opts.printPuzzle = false;
    } else if (arg == '--solution') {
      opts.printSolution = true;
    } else if (arg == '--nosolution') {
      opts.printSolution = false;
    } else if (arg == '--history') {
      opts.printHistory = true;
    } else if (arg == '--nohistory') {
      opts.printHistory = false;
    } else if (arg == '--instructions') {
      opts.printInstructions = true;
    } else if (arg == '--noinstructions') {
      opts.printInstructions = false;
    } else if (arg == '--stats') {
      opts.printStats = true;
    } else if (arg == '--nostats') {
      opts.printStats = false;
    } else if (arg == '--timer') {
      opts.timer = true;
    } else if (arg == '--notimer') {
      opts.timer = false;
    } else if (arg == '--count-solutions') {
      opts.countSolutions = true;
    } else if (arg == '--nocount-solutions') {
      opts.countSolutions = false;
    } else if (arg == '--threads') {
      // Accepted for compatibility; this port is single threaded.
      i++;
      if (i >= argv.length) {
        stderr.writeln('Please specify a number of threads.');
        exit(1);
      }
      if (int.tryParse(argv[i]) == null) {
        stderr.writeln('Invalid number of threads: ${argv[i]}');
        exit(1);
      }
    } else if (arg == '--generate') {
      opts.action = Action.generate;
      opts.printPuzzle = true;
      if (i + 1 < argv.length && !argv[i + 1].startsWith('-')) {
        opts.numberToGenerate = int.tryParse(argv[i + 1]) ?? 0;
        if (opts.numberToGenerate <= 0) {
          stderr.writeln('Bad number of puzzles to generate: ${argv[i + 1]}');
          exit(1);
        }
        i++;
      }
    } else if (arg == '--difficulty') {
      if (argv.length <= i + 1) {
        stderr.writeln('Please specify a difficulty.');
        exit(1);
      }
      final value = argv[i + 1];
      final difficulty = value.toLowerCase() == 'any'
          ? Difficulty.unknown
          : Difficulty.parse(value);
      if (difficulty == null) {
        stderr.writeln(
            'Difficulty expected to be simple, easy, intermediate, expert, or any, not $value');
        exit(1);
      }
      opts.difficulty = difficulty;
      i++;
    } else if (arg == '--symmetry') {
      if (argv.length <= i + 1) {
        stderr.writeln('Please specify a symmetry.');
        exit(1);
      }
      final symmetry = Symmetry.parse(argv[i + 1]);
      if (symmetry == null) {
        stderr.writeln(
            'Symmetry expected to be none, rotate90, rotate180, mirror, flip, or random, not ${argv[i + 1]}');
        exit(1);
      }
      opts.symmetry = symmetry;
      i++;
    } else if (arg == '--solve') {
      opts.action = Action.solve;
      opts.printSolution = true;
    } else if (arg == '--log-history') {
      opts.logHistory = true;
    } else if (arg == '--nolog-history') {
      opts.logHistory = false;
    } else if (arg == '--one-line') {
      opts.printStyle = PrintStyle.oneLine;
    } else if (arg == '--compact') {
      opts.printStyle = PrintStyle.compact;
    } else if (arg == '--readable') {
      opts.printStyle = PrintStyle.readable;
    } else if (arg == '--csv') {
      opts.printStyle = PrintStyle.csv;
    } else if (arg == '-n' || arg == '--number') {
      if (i + 1 < argv.length) {
        opts.numberToGenerate = int.tryParse(argv[i + 1]) ?? 0;
        if (opts.numberToGenerate <= 0) {
          stderr.writeln('Bad number of puzzles to generate: ${argv[i + 1]}');
          exit(1);
        }
        i++;
      } else {
        stderr.writeln('Please specify a number.');
        exit(1);
      }
    } else if (arg == '-h' || arg == '--help' || arg == 'help' || arg == '?') {
      _printHelp();
      exit(0);
    } else if (arg == '--version') {
      stdout.writeln('qqwing ${QQWing.version}');
      exit(0);
    } else if (arg == '--about') {
      _printAbout();
      exit(0);
    } else {
      stdout.writeln("Unknown argument: '$arg'");
      _printHelp();
      exit(0);
    }
  }

  if (opts.action == Action.none) {
    stdout.writeln('Either --solve or --generate must be specified.');
    _printHelp();
    exit(1);
  }

  // If printing out CSV, print a header
  if (opts.printStyle == PrintStyle.csv) {
    stdout.write('${opts.printPuzzle ? 'Puzzle,' : ''}'
        '${opts.printSolution ? 'Solution,' : ''}'
        '${opts.printHistory ? 'Solve History,' : ''}'
        '${opts.printInstructions ? 'Solve Instructions,' : ''}'
        '${opts.countSolutions ? 'Solution Count,' : ''}'
        '${opts.timer ? 'Time (milliseconds),' : ''}'
        '${opts.printStats ? 'Givens,Singles,Hidden Singles,Naked Pairs,Hidden Pairs,Pointing Pairs/Triples,Box/Line Intersections,Guesses,Backtracks,Difficulty' : ''}');
    stdout.writeln();
  }

  final ss = QQWing()
    ..setRecordHistory(opts.printHistory ||
        opts.printInstructions ||
        opts.printStats ||
        opts.difficulty != Difficulty.unknown)
    ..setLogHistory(opts.logHistory)
    ..setPrintStyle(opts.printStyle);

  final puzzles = opts.action == Action.solve
      ? _readPuzzles(await _readStdin())
      : const <List<int>>[];

  int generated = 0;
  int solved = 0;
  int index = 0;

  while (true) {
    final int puzzleStartTime = DateTime.now().microsecondsSinceEpoch;
    final output = StringBuffer();
    bool havePuzzle = false;

    if (opts.action == Action.generate) {
      havePuzzle = ss.generatePuzzleSymmetry(opts.symmetry);
      if (!havePuzzle && opts.printPuzzle) {
        output.write('Could not generate puzzle.');
        if (opts.printStyle == PrintStyle.csv) {
          output.write(',');
          output.write(nl);
        } else {
          output.write(nl);
        }
      }
    } else {
      if (index < puzzles.length) {
        final List<int> puzzle = puzzles[index++];
        havePuzzle = ss.setPuzzle(puzzle);
        if (!havePuzzle) {
          if (opts.printPuzzle) {
            output.write(ss.getPuzzleString());
          }
          if (opts.printSolution) {
            output.write('Puzzle is not possible.');
            if (opts.printStyle == PrintStyle.csv) {
              output.write(',');
            } else {
              output.write(nl);
            }
          }
        }
      } else {
        break;
      }
    }

    int solutions = 0;

    if (havePuzzle) {
      // Count the solutions if requested.
      // (Must be done before solving, as it would mess up the stats.)
      if (opts.countSolutions) {
        solutions = ss.countSolutions();
      }

      // Solve the puzzle
      if (opts.printSolution ||
          opts.printHistory ||
          opts.printStats ||
          opts.printInstructions ||
          opts.difficulty != Difficulty.unknown) {
        ss.solve();
      }

      // Bail out if it didn't meet the difficulty standards for generation
      if (opts.action == Action.generate) {
        if (opts.difficulty != Difficulty.unknown &&
            opts.difficulty != ss.getDifficulty()) {
          havePuzzle = false;
        } else {
          generated++;
        }
      }
    }

    // Check havePuzzle again, it may have changed based on difficulty
    if (havePuzzle) {
      final int puzzleDoneTime = DateTime.now().microsecondsSinceEpoch;

      // Print the puzzle itself.
      if (opts.printPuzzle) output.write(ss.getPuzzleString());

      // Print the solution if there is one
      if (opts.printSolution) {
        if (ss.isSolved()) {
          output.write(ss.getSolutionString());
        } else {
          output.write('Puzzle has no solution.');
          if (opts.printStyle == PrintStyle.csv) {
            output.write(',');
          } else {
            output.write(nl);
          }
        }
      }

      // Print the steps taken to solve or attempt to solve the puzzle.
      if (opts.printHistory) output.write(ss.getSolveHistoryString());
      // Print the instructions for solving the puzzle
      if (opts.printInstructions) output.write(ss.getSolveInstructionsString());

      // Print the number of solutions to the puzzle.
      if (opts.countSolutions) {
        if (opts.printStyle == PrintStyle.csv) {
          output.write('$solutions,');
        } else {
          if (solutions == 0) {
            output.write('There are no solutions to the puzzle.');
            output.write(nl);
          } else if (solutions == 1) {
            output.write('The solution to the puzzle is unique.');
            output.write(nl);
          } else {
            output.write('There are $solutions solutions to the puzzle.');
            output.write(nl);
          }
        }
      }

      // Print out the time it took to solve the puzzle.
      if (opts.timer) {
        final double t = (puzzleDoneTime - puzzleStartTime) / 1000.0;
        if (opts.printStyle == PrintStyle.csv) {
          output.write('$t,');
        } else {
          output.write('Time: $t milliseconds');
          output.write(nl);
        }
      }

      // Print any stats we were able to gather while solving the puzzle.
      if (opts.printStats) {
        final int givenCount = ss.getGivenCount();
        final int singleCount = ss.getSingleCount();
        final int hiddenSingleCount = ss.getHiddenSingleCount();
        final int nakedPairCount = ss.getNakedPairCount();
        final int hiddenPairCount = ss.getHiddenPairCount();
        final int pointingPairTripleCount = ss.getPointingPairTripleCount();
        final int boxReductionCount = ss.getBoxLineReductionCount();
        final int guessCount = ss.getGuessCount();
        final int backtrackCount = ss.getBacktrackCount();
        final String difficultyString = ss.getDifficultyAsString();
        if (opts.printStyle == PrintStyle.csv) {
          output.write('$givenCount,$singleCount,$hiddenSingleCount,'
              '$nakedPairCount,$hiddenPairCount,$pointingPairTripleCount,'
              '$boxReductionCount,$guessCount,$backtrackCount,'
              '$difficultyString,');
        } else {
          output.write('Number of Givens: $givenCount$nl');
          output.write('Number of Singles: $singleCount$nl');
          output.write('Number of Hidden Singles: $hiddenSingleCount$nl');
          output.write('Number of Naked Pairs: $nakedPairCount$nl');
          output.write('Number of Hidden Pairs: $hiddenPairCount$nl');
          output.write(
              'Number of Pointing Pairs/Triples: $pointingPairTripleCount$nl');
          output.write(
              'Number of Box/Line Intersections: $boxReductionCount$nl');
          output.write('Number of Guesses: $guessCount$nl');
          output.write('Number of Backtracks: $backtrackCount$nl');
          output.write('Difficulty: $difficultyString$nl');
        }
      }
      if (opts.action == Action.solve) solved++;
    }

    if (output.length > 0) {
      if (opts.printStyle == PrintStyle.csv) output.write(nl);
      stdout.write(output);
    }

    if (opts.action == Action.generate && generated >= opts.numberToGenerate) {
      break;
    }
  }

  final int applicationDoneTime = DateTime.now().microsecondsSinceEpoch;
  // Print out the time it took to do everything
  if (opts.timer) {
    final double t = (applicationDoneTime - applicationStartTime) / 1000000.0;
    final int count =
        opts.action == Action.generate ? opts.numberToGenerate : solved;
    stdout.writeln('$count puzzle${count == 1 ? '' : 's'} '
        '${opts.action == Action.generate ? 'generated' : 'solved'} in $t seconds.');
  }
}

Future<String> _readStdin() async {
  final bytes = <int>[];
  await for (final chunk in stdin) {
    bytes.addAll(chunk);
  }
  return utf8.decode(bytes, allowMalformed: true);
}

/// Any digit or period is used to fill the sudoku, any other character is
/// ignored. A trailing partial puzzle is dropped.
List<List<int>> _readPuzzles(String input) {
  final puzzles = <List<int>>[];
  var current = <int>[];
  for (final int c in input.codeUnits) {
    if (c >= 0x31 && c <= 0x39) {
      current.add(c - 0x30);
    } else if (c == 0x2e || c == 0x30) {
      current.add(0);
    } else {
      continue;
    }
    if (current.length == QQWing.boardSize) {
      puzzles.add(current);
      current = <int>[];
    }
  }
  return puzzles;
}

void _printAbout() {
  stdout.writeln('qqwing - Sudoku solver and generator');
  stdout.writeln(
      'Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/');
  stdout.writeln('Copyright (C) 2007 Jacques Bensimon (jacques@ipm.com)');
  stdout.writeln('Copyright (C) 2007 Joel Yarde (joel.yarde - gmail.com)');
  stdout.writeln('');
  stdout.writeln(
      'This program is free software; you can redistribute it and/or modify');
  stdout.writeln(
      'it under the terms of the GNU General Public License as published by');
  stdout.writeln(
      'the Free Software Foundation; either version 2 of the License, or');
  stdout.writeln('(at your option) any later version.');
  stdout.writeln('');
  stdout.writeln(
      'This program is distributed in the hope that it will be useful,');
  stdout.writeln(
      'but WITHOUT ANY WARRANTY; without even the implied warranty of');
  stdout.writeln(
      'MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the');
  stdout.writeln('GNU General Public License for more details.');
  stdout.writeln('');
  stdout.writeln(
      'You should have received a copy of the GNU General Public License along');
  stdout.writeln(
      'with this program; if not, write to the Free Software Foundation, Inc.,');
  stdout.writeln('51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.');
}

void _printHelp() {
  stdout.writeln('qqwing <options>');
  stdout.writeln('Sudoku solver and generator.');
  stdout.writeln('  --generate <num>     Generate new puzzles');
  stdout.writeln('  --solve              Solve all the puzzles from standard input');
  stdout.writeln(
      '  --difficulty <diff>  Generate only simple, easy, intermediate, expert, or any');
  stdout.writeln(
      '  --symmetry <sym>     Symmetry: none, rotate90, rotate180, mirror, flip, or random');
  stdout.writeln(
      '  --puzzle             Print the puzzle (default when generating)');
  stdout.writeln(
      '  --nopuzzle           Do not print the puzzle (default when solving)');
  stdout.writeln(
      '  --solution           Print the solution (default when solving)');
  stdout.writeln(
      '  --nosolution         Do not print the solution (default when generating)');
  stdout.writeln(
      '  --stats              Print statistics about moves used to solve the puzzle');
  stdout.writeln('  --nostats            Do not print statistics (default)');
  stdout.writeln(
      '  --timer              Print time to generate or solve each puzzle');
  stdout.writeln(
      '  --notimer            Do not print solve or generation times (default)');
  stdout.writeln(
      '  --count-solutions    Count the number of solutions to puzzles');
  stdout.writeln(
      '  --nocount-solutions  Do not count the number of solutions (default)');
  stdout.writeln(
      '  --history            Print trial and error used when solving');
  stdout.writeln(
      '  --nohistory          Do not print trial and error to solve (default)');
  stdout.writeln(
      '  --instructions       Print the steps (at least 81) needed to solve the puzzle');
  stdout.writeln('  --noinstructions     Do not print steps to solve (default)');
  stdout.writeln(
      '  --log-history        Print trial and error to solve as it happens');
  stdout.writeln(
      '  --nolog-history      Do not print trial and error  to solve as it happens');
  stdout.writeln(
      '  --one-line           Print puzzles on one line of 81 characters');
  stdout.writeln('  --compact            Print puzzles on 9 lines of 9 characters');
  stdout.writeln(
      '  --readable           Print puzzles in human readable form (default)');
  stdout.writeln(
      '  --csv                Output CSV format with one line puzzles');
  stdout.writeln('  --help               Print this message');
  stdout.writeln('  --about              Author and license information');
  stdout.writeln('  --version            Display current version number');
}
