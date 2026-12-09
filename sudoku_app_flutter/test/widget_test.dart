/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku_app/confetti.dart';
import 'package:sudoku_app/game.dart';
import 'package:sudoku_app/generator.dart';
import 'package:sudoku_app/leaderboard.dart';
import 'package:sudoku_app/l10n/app_localizations.dart';
import 'package:sudoku_app/main.dart';
import 'package:sudoku_app/sos_panel.dart';

const String puzzle =
    '.9..4...7..2.61.3..6..839.1274.....8.......9.......2....7......3.....86481......9';
const String solution =
    '193245687782961435465783921274639158658412793931578246547896312329157864816324579';
const String almostDone =
    '19324568778296143546578392127463915865841279393157824654789631232915786481632457.';

List<int> digits(String board) => [
  for (final c in board.split('')) c == '.' ? 0 : int.parse(c),
];

PuzzleGenerator generatorFrom(String puzzleBoard) =>
    (level) async => (puzzle: digits(puzzleBoard), solution: digits(solution));

/// Creates a controller with a running game already saved, so the level
/// chooser stays closed on start.
Future<GameController> savedGame({PuzzleGenerator? generator}) async {
  final game = GameController(
    generator: generator ?? generatorFrom(puzzle),
    autoTick: false,
  );
  await game.newGame(Level.easy);
  return game;
}

Future<GameController> pumpApp(
  WidgetTester tester, {
  PuzzleGenerator? generator,
}) async {
  SharedPreferences.setMockInitialValues({});
  // Tall window so the whole board and the keypad are on screen.
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final game = await savedGame(generator: generator);
  await tester.pumpWidget(SudokuApp(controller: game));
  await tester.pumpAndSettle();
  return game;
}

void main() {
  testWidgets('asks for a level when no game is saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      SudokuApp(
        controller: GameController(
          generator: generatorFrom(puzzle),
          autoTick: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a level'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('level-EASY')));
    await tester.pumpAndSettle();

    expect(find.text('Difficulty: Easy'), findsOneWidget);
  });

  testWidgets('dismissing the level chooser shows the new game prompt', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      SudokuApp(
        controller: GameController(
          generator: generatorFrom(puzzle),
          autoTick: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a level'), findsNothing);
    expect(find.byKey(const ValueKey('new-game-empty')), findsOneWidget);
  });

  testWidgets('the keypad stays on screen in a short window', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = await savedGame();
    await tester.pumpWidget(SudokuApp(controller: game));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a cell and a number fills the cell', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a wrong value is counted as an error', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-9')));
    await tester.pump();

    expect(find.text('Errors: 1'), findsOneWidget);
  });

  testWidgets('notes mode writes annotations', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('notes')));
    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('delete clears the selected cell', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('erase')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsNothing,
    );
  });

  testWidgets('hint fills the cell and counts', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('hint')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(find.text('Hints: 1'), findsOneWidget);
  });

  testWidgets('a hint animates the cell it fills', (tester) async {
    await pumpApp(tester);

    expect(find.byKey(const ValueKey('hint-anim-0-0-0')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('hint')));
    await tester.pump();

    expect(find.byKey(const ValueKey('hint-anim-0-0-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('entry-anim-0-0-1')), findsNothing);

    double scale() => tester
        .widget<Transform>(
          find.descendant(
            of: find.byKey(const ValueKey('hint-anim-0-0-1')),
            matching: find.byType(Transform),
          ),
        )
        .transform
        .entry(0, 0);

    // Starts big and settles to its natural size.
    expect(scale(), greaterThan(1.4));
    await tester.pump(const Duration(milliseconds: 225));
    final mid = scale();
    // easeOutBack overshoots a bit past the final size.
    expect(mid, inExclusiveRange(0.9, 1.4));
    await tester.pump(const Duration(milliseconds: 600));
    expect(scale(), closeTo(1.0, 0.001));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('undo takes back the last digit', (tester) async {
    await pumpApp(tester);
    final undo = find.byKey(const ValueKey('undo'));
    expect(tester.widget<IconButton>(undo).onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();
    expect(tester.widget<IconButton>(undo).onPressed, isNotNull);

    await tester.tap(undo);
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsNothing,
    );
  });

  testWidgets('check says whether the grid is right, without naming a cell', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('check')));
    await tester.pumpAndSettle();

    expect(find.text('Everything is right so far'), findsOneWidget);
    // Nothing is highlighted as wrong.
    expect(find.text('Errors: 0'), findsOneWidget);
  });

  testWidgets('SOS explains a technique without filling anything', (
    tester,
  ) async {
    final game = await pumpApp(tester);
    final before = game.grid
        .expand((row) => row)
        .where((c) => c.value != 0)
        .length;

    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sos')));
    await tester.pumpAndSettle();

    // A draggable panel, not a modal dialog: the game stays usable.
    expect(find.byKey(const ValueKey('sos-text')), findsOneWidget);
    expect(find.byKey(const ValueKey('sos-candidates')), findsOneWidget);
    expect(find.byKey(const ValueKey('sos-action')), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(game.highlighted, isNotEmpty);
    final after = game.grid
        .expand((row) => row)
        .where((c) => c.value != 0)
        .length;
    expect(after, before);

    // It can be moved around.
    final panel = find.byWidgetPredicate((widget) => widget is SosPanel);
    final start = tester.getTopLeft(panel);
    await tester.drag(panel, const Offset(40, 60));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(panel), isNot(start));

    await tester.tap(find.byKey(const ValueKey('sos-close')));
    await tester.pumpAndSettle();
    expect(game.highlighted, isEmpty);
    expect(find.byKey(const ValueKey('sos-text')), findsNothing);
  });

  testWidgets('the check message is green when right and red when wrong', (
    tester,
  ) async {
    await pumpApp(tester);

    Future<Color?> checkColour() async {
      await tester.tap(find.byKey(const ValueKey('overflow')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('check')));
      await tester.pumpAndSettle();
      final snack = tester.widget<SnackBar>(find.byType(SnackBar));
      return snack.backgroundColor;
    }

    expect(await checkColour(), const Color(0xFF2E7D32));
    // Let the first snack bar go away, they are queued.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // A valid but wrong digit turns it red.
    await tester.tap(find.byKey(const ValueKey('cell-0-2')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-2')));
    await tester.pump();
    expect(await checkColour(), isNot(const Color(0xFF2E7D32)));
  });

  testWidgets('candidates can be shown for cells without notes', (
    tester,
  ) async {
    final game = await pumpApp(tester);
    expect(game.showCandidates, isFalse);

    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('candidates')));
    await tester.pumpAndSettle();

    expect(game.showCandidates, isTrue);
    // Pick an empty cell without notes and check its candidates are drawn.
    final index = List.generate(81, (i) => i).firstWhere((i) {
      final cell = game.grid[i ~/ 9][i % 9];
      return cell.value == 0 &&
          cell.notes.isEmpty &&
          game.autoCandidates[i].isNotEmpty;
    });
    final digit = (game.autoCandidates[index].toList()..sort()).first;
    expect(
      find.descendant(
        of: find.byKey(ValueKey('cell-${index ~/ 9}-${index % 9}')),
        matching: find.text('$digit'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('deleting a saved game asks first', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-for-later')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('resume-empty')));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);

    // The first tap only asks.
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this saved game?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(find.text('No saved games'), findsOneWidget);
  });

  testWidgets('two games can be saved and listed', (tester) async {
    await pumpApp(tester);
    Future<void> save() async {
      await tester.tap(find.byKey(const ValueKey('overflow')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('save-for-later')));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();
    await save();

    await tester.tap(find.byKey(const ValueKey('new-game-empty')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('level-HARD')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cell-1-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-2')));
    await tester.pump();
    await save();

    await tester.tap(find.byKey(const ValueKey('resume-empty')));
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNWidgets(2));
  });

  testWidgets('reset restores the original puzzle', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reset')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsNothing,
    );
  });

  testWidgets('new game asks for a level and shows it', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('new-game')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a level'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('level-EXPERT')));
    await tester.pumpAndSettle();

    expect(find.text('Difficulty: Expert'), findsOneWidget);
  });

  testWidgets('the theme can follow the system, or be forced', (tester) async {
    await pumpApp(tester);
    final preferences = await SharedPreferences.getInstance();

    // Default: follow the system.
    expect(find.byIcon(Icons.brightness_auto), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('theme')));
    await tester.pumpAndSettle();
    expect(find.text('Theme'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    expect(preferences.getString('theme'), 'dark');

    await tester.tap(find.byKey(const ValueKey('theme')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-light')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.light_mode), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('theme')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-system')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.brightness_auto), findsOneWidget);
    expect(preferences.getString('theme'), 'system');
  });

  testWidgets('typing a digit animates the cell', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    expect(find.byKey(const ValueKey('entry-anim-0-0-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('hint-anim-0-0-1')), findsNothing);

    double scale() => tester
        .widget<Transform>(
          find.descendant(
            of: find.byKey(const ValueKey('entry-anim-0-0-1')),
            matching: find.byType(Transform),
          ),
        )
        .transform
        .entry(0, 0);

    expect(scale(), closeTo(0.6, 0.05));
    await tester.pump(const Duration(milliseconds: 110));
    expect(scale(), inExclusiveRange(0.6, 1.0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(scale(), closeTo(1.0, 0.001));
  });

  testWidgets('hint is disabled and confetti plays once completed', (
    tester,
  ) async {
    await pumpApp(tester, generator: generatorFrom(almostDone));

    await tester.tap(find.byKey(const ValueKey('cell-8-8')));
    await tester.tap(find.byKey(const ValueKey('pad-9')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final hint = tester.widget<IconButton>(find.byKey(const ValueKey('hint')));
    expect(hint.onPressed, isNull);

    // Confetti rains over the whole screen while the effect runs.
    expect(find.byType(ConfettiOverlay), findsOneWidget);
    double progress() =>
        (tester
                    .widget<CustomPaint>(
                      find.byKey(const ValueKey('confetti-paint')),
                    )
                    .painter!
                as ConfettiPainter)
            .progress;
    expect(progress(), greaterThan(0));
    expect(progress(), lessThan(1));
    await tester.pump(const Duration(seconds: 5));
    expect(progress(), 1);

    // Unmount so the finished ticker does not outlive the test.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('save for later puts the game aside and can resume it', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-for-later')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('resume-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('new-game-empty')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('resume-empty')));
    await tester.pumpAndSettle();
    expect(find.text('Saved games'), findsOneWidget);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(find.text('Difficulty: Easy'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the level dialog offers the saved game after a restart', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-for-later')));
    await tester.pumpAndSettle();

    // Restart: unmount everything, then a fresh app with no game in progress
    // but a saved one.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      SudokuApp(
        key: UniqueKey(),
        controller: GameController(
          generator: generatorFrom(puzzle),
          autoTick: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a level'), findsOneWidget);
    expect(find.byKey(const ValueKey('resume-saved')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('resume-saved')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(find.text('Difficulty: Easy'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('cell-0-0')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a completed game shows up in the leaderboard', (tester) async {
    await pumpApp(tester, generator: generatorFrom(almostDone));

    await tester.tap(find.byKey(const ValueKey('cell-8-8')));
    await tester.tap(find.byKey(const ValueKey('pad-9')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('overflow')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('leaderboard')));
    await tester.pumpAndSettle();

    expect(find.text('Easy'), findsOneWidget);
    expect(find.textContaining('Errors: 0'), findsOneWidget);
  });

  testWidgets('an empty leaderboard says so', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const LeaderboardScreen(scores: []),
      ),
    );

    expect(find.text('No games played yet'), findsOneWidget);
  });

  testWidgets('completing the puzzle shows the congratulations dialog', (
    tester,
  ) async {
    await pumpApp(tester, generator: generatorFrom(almostDone));

    await tester.tap(find.byKey(const ValueKey('cell-8-8')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-9')));
    // No pumpAndSettle here: the confetti keeps the ticker busy.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Congratulations!'), findsOneWidget);
    // The card also summarises the round.
    expect(
      find.descendant(of: find.byType(Dialog), matching: find.text('Easy')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Errors: 0'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('completion-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Congratulations!'), findsNothing);
  });
}
