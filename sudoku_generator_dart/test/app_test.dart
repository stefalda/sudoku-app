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

import 'package:test/test.dart';

/// Port of qqwing-1.3.4/test/app/*.sh against the Dart CLI.
late String exe;

typedef CliResult = ({int code, String out, String err});

Future<CliResult> cli(List<String> args, {String? input}) async {
  final process = await Process.start(exe, args);
  if (input != null) process.stdin.write(input);
  await process.stdin.close();
  final out = await process.stdout.transform(utf8.decoder).join();
  final err = await process.stderr.transform(utf8.decoder).join();
  return (code: await process.exitCode, out: out, err: err);
}

String oneLine(String s) => s.trim();

/// Checks a puzzle behaves like test/app/helper/generate.sh expects.
Future<void> checkGenerated(String puzzle, String? expectedDifficulty) async {
  expect(puzzle, matches(RegExp(r'^[0-9.]{81}$')));
  expect(puzzle.replaceAll('.', '').length, greaterThanOrEqualTo(15),
      reason: 'at least 15 givens');
  expect(puzzle.replaceAll(RegExp('[0-9]'), '').length,
      greaterThanOrEqualTo(30),
      reason: 'at least 30 unknowns');

  final solved = await cli(['--solve', '--one-line'], input: puzzle);
  final solution = solved.out.trim();
  expect(RegExp(puzzle).hasMatch(solution), isTrue,
      reason: 'solution does not match puzzle: $solution');

  final counted = await cli(
      ['--solve', '--one-line', '--count-solutions'],
      input: puzzle);
  expect(counted.out.trim().split('\n').last,
      'The solution to the puzzle is unique.');

  if (expectedDifficulty != null) {
    final stats = await cli(['--solve', '--stats'], input: puzzle);
    expect(stats.out, contains('Difficulty: $expectedDifficulty'));
  }
}

Future<String> generated({
  String? difficulty,
  String? symmetry,
  List<String> extra = const [],
}) async {
  final args = ['--generate', '--one-line'];
  if (difficulty != null) args.addAll(['--difficulty', difficulty]);
  if (symmetry != null) args.addAll(['--symmetry', symmetry]);
  final result = await cli([...args, ...extra]);
  expect(result.code, 0, reason: result.err);
  return oneLine(result.out);
}

bool filled(String board, int row, int col) => board[row * 9 + col] != '.';

bool isSymmetric(String board, String kind) {
  for (int i = 0; i < 9; i++) {
    for (int j = 0; j < 9; j++) {
      final bool mirror;
      switch (kind) {
        case 'mirror':
          mirror = filled(board, i, 8 - j);
        case 'flip':
          mirror = filled(board, 8 - i, j);
        case 'rotate180':
          mirror = filled(board, 8 - i, 8 - j);
        case 'rotate90':
          mirror = filled(board, j, 8 - i);
        default:
          throw ArgumentError(kind);
      }
      if (filled(board, i, j) != mirror) return false;
    }
  }
  return true;
}

/// Port of build/src-first-comment.pl for a C style comment.
String firstComment(String source) {
  final collected = <String>[];
  var inComment = false;
  for (final line in source.split('\n')) {
    if (!inComment) {
      if (!line.startsWith('/*')) continue;
      inComment = true;
    }
    collected.add(line.replaceFirst(RegExp(r'^((/\*)|( ?\*/?)) ?'), ''));
    if (line.contains('*/') && !line.startsWith('/*')) break;
  }
  final out = <String>[];
  var sawBlank = false;
  for (final line in collected) {
    if (line.trim().isEmpty) {
      sawBlank = true;
      continue;
    }
    if (out.isNotEmpty && sawBlank) out.add('');
    out.add(line);
    sawBlank = false;
  }
  return out.join('\n');
}

void main() {
  setUpAll(() async {
    final compile = await Process.run(
        Platform.resolvedExecutable,
        ['compile', 'exe', 'bin/qqwing.dart', '-o', 'target/qqwing-test']);
    expect(compile.exitCode, 0,
        reason: '${compile.stdout}\n${compile.stderr}');
    exe = 'target/qqwing-test';
  });

  test('version', () async {
    final result = await cli(['--version']);
    expect(oneLine(result.out), 'qqwing 1.3.4');
  });

  test('help', () async {
    final result = await cli(['--help']);
    expect(oneLine(result.out), '''
qqwing <options>
Sudoku solver and generator.
  --generate <num>     Generate new puzzles
  --solve              Solve all the puzzles from standard input
  --difficulty <diff>  Generate only simple, easy, intermediate, expert, or any
  --symmetry <sym>     Symmetry: none, rotate90, rotate180, mirror, flip, or random
  --puzzle             Print the puzzle (default when generating)
  --nopuzzle           Do not print the puzzle (default when solving)
  --solution           Print the solution (default when solving)
  --nosolution         Do not print the solution (default when generating)
  --stats              Print statistics about moves used to solve the puzzle
  --nostats            Do not print statistics (default)
  --timer              Print time to generate or solve each puzzle
  --notimer            Do not print solve or generation times (default)
  --count-solutions    Count the number of solutions to puzzles
  --nocount-solutions  Do not count the number of solutions (default)
  --history            Print trial and error used when solving
  --nohistory          Do not print trial and error to solve (default)
  --instructions       Print the steps (at least 81) needed to solve the puzzle
  --noinstructions     Do not print steps to solve (default)
  --log-history        Print trial and error to solve as it happens
  --nolog-history      Do not print trial and error  to solve as it happens
  --one-line           Print puzzles on one line of 81 characters
  --compact            Print puzzles on 9 lines of 9 characters
  --readable           Print puzzles in human readable form (default)
  --csv                Output CSV format with one line puzzles
  --help               Print this message
  --about              Author and license information
  --version            Display current version number''');
  });

  test('about matches the source copyright header', () async {
    final result = await cli(['--about']);
    final header = firstComment(File('lib/src/qqwing.dart').readAsStringSync());
    expect(oneLine(result.out), header);
  });

  test('unknown argument', () async {
    final result = await cli(['--xyzzy']);
    expect(result.out.split('\n').first, "Unknown argument: '--xyzzy'");
    expect(result.code, 0);
  });

  test('bad difficulty', () async {
    final result = await cli(['--difficulty', 'foo']);
    expect(oneLine(result.err),
        'Difficulty expected to be simple, easy, intermediate, expert, or any, not foo');
  });

  test('missing difficulty', () async {
    final result = await cli(['--difficulty']);
    expect(oneLine(result.err), 'Please specify a difficulty.');
  });

  test('bad symmetry', () async {
    final result = await cli(['--symmetry', 'foo']);
    expect(oneLine(result.err),
        'Symmetry expected to be none, rotate90, rotate180, mirror, flip, or random, not foo');
  });

  test('missing symmetry', () async {
    final result = await cli(['--symmetry']);
    expect(oneLine(result.err), 'Please specify a symmetry.');
  });

  test('bad and zero generate numbers', () async {
    expect(oneLine((await cli(['--generate', 'foo'])).err),
        'Bad number of puzzles to generate: foo');
    expect(oneLine((await cli(['--generate', '0'])).err),
        'Bad number of puzzles to generate: 0');
    expect(oneLine((await cli(['-n'])).err), 'Please specify a number.');
  });

  test('missing action', () async {
    final result = await cli([]);
    expect(result.out.split('\n').first,
        'Either --solve or --generate must be specified.');
    expect(result.code, 1);
  });

  test('generate defaults', () async {
    await checkGenerated(await generated(), null);
  });

  for (final symmetry in ['rotate90', 'rotate180', 'mirror', 'flip']) {
    test('generate $symmetry', () async {
      final puzzle = await generated(symmetry: symmetry);
      expect(isSymmetric(puzzle, symmetry), isTrue,
          reason: 'not $symmetry symmetric: $puzzle');
      await checkGenerated(puzzle, null);
    });
  }

  test('generate random symmetry', () async {
    // Upstream Java can pick RANDOM, which means "no symmetry"; the C++/JS
    // behaviour (always one of the four real symmetries) is what we want.
    for (int i = 0; i < 3; i++) {
      final puzzle = await generated(symmetry: 'random');
      expect(['rotate90', 'rotate180', 'mirror', 'flip'].any(
          (kind) => isSymmetric(puzzle, kind)), isTrue, reason: puzzle);
      await checkGenerated(puzzle, null);
    }
  });

  for (final difficulty in ['simple', 'easy', 'intermediate', 'expert']) {
    test('generate $difficulty', () async {
      final puzzle = await generated(difficulty: difficulty);
      await checkGenerated(puzzle, difficulty[0].toUpperCase() +
          difficulty.substring(1));
    });
  }

  test('compact output', () async {
    final result = await cli(['--generate', '--compact']);
    final lines = result.out.trim().split('\n');
    expect(lines.length, 9);
    expect(lines, everyElement(matches(RegExp(r'^[.0-9]{9}$'))));
  });

  test('readable output', () async {
    final result = await cli(['--generate']);
    final lines = result.out.split('\n');
    while (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }
    expect(lines.length, 11);
    expect(lines, everyElement(matches(RegExp(r'^([ .|0-9]|-){22,23}$'))));
    expect(lines[3], '-------|-------|-------');
    expect(lines[7], '-------|-------|-------');
  });

  test('one line output', () async {
    final result = await cli(['--generate', '--one-line']);
    expect(result.out.trim(), matches(RegExp(r'^[0-9.]{81}$')));
  });

  test('csv output', () async {
    final result = await cli(['--solve', '--csv'],
        input:
            '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9');
    final lines = result.out.split('\n');
    expect(lines.first, 'Solution,');
    expect(RegExp(r'^[0-9]{81},$').hasMatch(lines[1]), isTrue);
  });

  test('solve simple', () async {
    final result = await cli(['--solve', '--one-line'],
        input:
            '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9');
    expect(
        oneLine(result.out),
        '193245687782961435465783921274639158658412793931578246547896312329157864816324579');
  });

  test('solve easy', () async {
    final result = await cli(['--solve', '--one-line'],
        input:
            '96..3...8...7..64.8.7......7.....8.55.6.7..19.39.8..67.981............3.6.....9..');
    expect(
        oneLine(result.out),
        '962435178153798642847612593714963825586274319239581467398126754471859236625347981');
  });

  test('solve intermediate', () async {
    final result = await cli(['--solve', '--one-line'],
        input:
            '..8........6.41....7.52......51....96....92..4.9...81.........7.....6...9..2.86.5');
    expect(
        oneLine(result.out),
        '328697541596841723174523968285164379617389254439752816862435197753916482941278635');
  });

  test('solve expert', () async {
    final result = await cli(['--solve', '--one-line'],
        input:
            '29...3.7..5......2....1..5.....62.....35.9...........4..71...3.164.2......9.76...');
    expect(
        oneLine(result.out),
        '291653478358947162746218359975462813413589726682731594827194635164325987539876241');
  });

  test('stats golden output', () async {
    final result = await cli(
        ['--solve', '--csv', '--log-history', '--stats'],
        input:
            '9..6...7...1..428.7..2.............81.8....45.9..4.6....7.9.5.....4.5....1..6..29');
    expect(result.out,
        File('test/fixtures/stats-solve.expected').readAsStringSync());
  });

  test('impossible puzzle', () async {
    final result =
        await cli(['--solve'], input: List.filled(81, '1').join());
    expect(oneLine(result.out), 'Puzzle is not possible.');
  });

  test('ignores non sudoku characters and solves many puzzles', () async {
    const first =
        '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9';
    final input = 'puzzle one: $first\n\n-- puzzle two --\n${first.replaceAll('.', '0')}\n';
    final result = await cli(['--solve', '--one-line'], input: input);
    final lines = result.out.trim().split('\n');
    expect(lines.length, 2);
    expect(lines[0], lines[1]);
  });

  test('timer', () async {
    final result = await cli(['--generate', '--timer', '--one-line']);
    final lines = result.out.trim().split('\n');
    expect(lines, contains(matches(RegExp(r'^Time: .* milliseconds$'))));
    expect(lines.last, matches(RegExp(r'^1 puzzle generated in .* seconds\.$')));
  });

  test('accepted but ignored threads option', () async {
    final result = await cli(['--generate', '--one-line', '--threads', '4']);
    expect(result.code, 0, reason: result.err);
    expect(result.out.trim(), matches(RegExp(r'^[0-9.]{81}$')));
  });
}
