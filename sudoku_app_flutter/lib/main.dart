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
import 'package:shared_preferences/shared_preferences.dart';

import 'confetti.dart';
import 'controls.dart';
import 'game.dart';
import 'l10n/app_localizations.dart';
import 'leaderboard.dart';
import 'puzzle_entry.dart';
import 'saved_games.dart';
import 'sos.dart';
import 'sudoku_grid.dart';

void main() => runApp(const SudokuApp());

/// The language chosen by the player. A null value means "follow the system".
class LocaleController extends ValueNotifier<Locale?> {
  LocaleController() : super(null);

  static const String localeKey = 'locale';

  Future<void> restore() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(localeKey);
    value = (saved == null || saved == 'system') ? null : Locale(saved);
  }

  Future<void> select(Locale? locale) async {
    value = locale;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(localeKey, locale?.languageCode ?? 'system');
  }
}

class SudokuApp extends StatefulWidget {
  const SudokuApp({super.key, this.controller, this.localeController});

  /// Injected by tests; production uses a controller backed by qqwing.
  final GameController? controller;
  final LocaleController? localeController;

  @override
  State<SudokuApp> createState() => _SudokuAppState();
}

class _SudokuAppState extends State<SudokuApp> {
  static const String themeKey = 'theme';

  late final GameController game = widget.controller ?? GameController();
  late final LocaleController locale =
      widget.localeController ?? LocaleController();
  ThemeMode themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _restoreTheme();
    locale.restore();
    game.restore();
  }

  Future<void> _restoreTheme() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(themeKey);
    if (!mounted || saved == null) return;
    setState(() {
      themeMode = ThemeMode.values.firstWhere(
        (mode) => mode.name == saved,
        orElse: () => ThemeMode.system,
      );
    });
  }

  Future<void> _setTheme(ThemeMode mode) async {
    setState(() => themeMode = mode);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(themeKey, mode.name);
  }

  @override
  void dispose() {
    game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: locale,
      builder: (context, appLocale, _) => MaterialApp(
        title: 'Sudoku',
        debugShowCheckedModeBanner: false,
        locale: appLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        themeMode: themeMode,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: GameScreen(
          game: game,
          locale: locale,
          themeMode: themeMode,
          onThemeSelected: _setTheme,
        ),
      ),
    );
  }

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1790A9),
      brightness: brightness,
    ),
  );
}

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.game,
    required this.locale,
    required this.themeMode,
    required this.onThemeSelected,
  });

  final GameController game;
  final LocaleController locale;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode) onThemeSelected;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late int _handledCompletions = widget.game.completedCount;
  bool _levelDialogOpen = false;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGameChanged);
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGameChanged);
    super.dispose();
  }

  void _onGameChanged() {
    _maybeAskLevel();
    if (widget.game.completedCount <= _handledCompletions) return;
    _handledCompletions = widget.game.completedCount;
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.congratulations),
        content: Text(l10n.sudokuCompleted),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseLevel() async {
    if (_levelDialogOpen) return;
    _levelDialogOpen = true;
    final choice = await showLevelDialog(
      context,
      canResume: widget.game.hasSavedGame,
    );
    _levelDialogOpen = false;
    if (!mounted) return;
    switch (choice) {
      case null:
        widget.game.skipLevelPrompt();
      case LevelPicked(:final level):
        await widget.game.newGame(level);
      case ResumeSaved():
        widget.game.skipLevelPrompt();
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (context) => SavedGamesScreen(game: widget.game),
          ),
        );
      case InsertPuzzle():
        widget.game.skipLevelPrompt();
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (context) => PuzzleEntryScreen(game: widget.game),
          ),
        );
    }
  }

  /// Shows the level chooser as soon as it is known that no game is running.
  void _maybeAskLevel() {
    if (!widget.game.needsLevel || _levelDialogOpen || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.game.needsLevel) _chooseLevel();
    });
  }

  Future<void> _chooseLanguage() async {
    final l10n = AppLocalizations.of(context);
    final choice = await showDialog<({Locale? locale})>(
      context: context,
      builder: (context) {
        final selected = widget.locale.value;
        Widget option(String label, Locale? locale) => ListTile(
          key: ValueKey('language-${locale?.languageCode ?? 'system'}'),
          title: Text(label),
          trailing: selected == locale ? const Icon(Icons.check) : null,
          onTap: () => Navigator.pop(context, (locale: locale)),
        );
        return AlertDialog(
          title: Text(l10n.language),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              option(l10n.languageSystem, null),
              option('English', const Locale('en')),
              option('Italiano', const Locale('it')),
            ],
          ),
        );
      },
    );
    if (choice == null) return;
    await widget.locale.select(choice.locale);
  }

  Future<void> _chooseTheme() async {
    final l10n = AppLocalizations.of(context);
    final choice = await showDialog<ThemeMode>(
      context: context,
      builder: (context) {
        Widget option(String label, ThemeMode mode, IconData icon) => ListTile(
          key: ValueKey('theme-${mode.name}'),
          leading: Icon(icon),
          title: Text(label),
          trailing: widget.themeMode == mode ? const Icon(Icons.check) : null,
          onTap: () => Navigator.pop(context, mode),
        );
        return AlertDialog(
          title: Text(l10n.theme),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              option(l10n.themeSystem, ThemeMode.system, Icons.brightness_auto),
              option(l10n.themeLight, ThemeMode.light, Icons.light_mode),
              option(l10n.themeDark, ThemeMode.dark, Icons.dark_mode),
            ],
          ),
        );
      },
    );
    if (choice == null) return;
    await widget.onThemeSelected(choice);
  }

  Future<void> _openSavedGames() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => SavedGamesScreen(game: widget.game),
      ),
    );
  }

  void _sos() {
    if (!widget.game.hasGame || widget.game.completed) return;
    final l10n = AppLocalizations.of(context);
    final values = [
      for (final row in widget.game.grid)
        for (final cell in row) cell.value,
    ];
    final hint = findHint(values);
    widget.game.setHighlighted({...?hint?.cells});
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(hint == null ? l10n.sosTitle : _techniqueName(hint, l10n)),
        content: Text(_describe(hint, l10n)),
        actions: [
          TextButton(
            onPressed: () {
              widget.game.setHighlighted(const <int>{});
              Navigator.pop(context);
            },
            child: Text(l10n.sosClose),
          ),
        ],
      ),
    ).then((_) => widget.game.setHighlighted(const <int>{}));
  }

  String _cell(int index) => 'R${index ~/ 9 + 1}C${index % 9 + 1}';

  String _unitName(SosUnit unit, int index, AppLocalizations l10n) =>
      switch (unit) {
        SosUnit.row => l10n.sosUnitRow(index + 1),
        SosUnit.column => l10n.sosUnitColumn(index + 1),
        SosUnit.box => l10n.sosUnitBox(index + 1),
      };

  String _cells(List<int> indexes) => indexes.map(_cell).join(', ');

  String _digits(List<int> values) => values.join(' e ');

  String _techniqueName(SosHint hint, AppLocalizations l10n) =>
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

  String _describe(SosHint? hint, AppLocalizations l10n) {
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
        final line = _unitName(lineUnit, lineIndex, l10n);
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
        final unitName = _unitName(unit, unitIndex, l10n);
        final naked =
            technique == SosTechnique.nakedPair ||
            technique == SosTechnique.nakedTriple;
        return naked
            ? l10n.sosNakedSubsetText(
                eliminations.length,
                _cells(pattern),
                unitName,
                _digits(values),
              )
            : l10n.sosHiddenSubsetText(
                eliminations.length,
                _cells(pattern),
                unitName,
                _digits(values),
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
          _digits(pivotValues),
          _cell(pivot),
          _cell(firstPincer),
          _cell(secondPincer),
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
      case SosEmptyRectangle(
        :final value,
        :final boxIndex,
        :final eliminations,
      ):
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
          _cell(first),
          _cell(second),
          _digits(digits),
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
          _digits(digits),
          _cells(rectangle),
          eliminations.map((e) => e.value).toSet().join(' e '),
          _cell(target),
        );
      case SosXYChain(:final value, :final chain, :final eliminations):
        return l10n.sosXYChainText(
          value,
          chain.map(_cell).join(' → '),
          eliminations.length,
        );
      case null:
        return l10n.sosNone;
    }
  }

  void _check() {
    if (!widget.game.hasGame) return;
    final l10n = AppLocalizations.of(context);
    final correct = widget.game.matchesSolution;
    final background = correct
        ? const Color(0xFF2E7D32)
        : Theme.of(context).colorScheme.error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: background,
        content: Row(
          children: [
            Icon(
              correct ? Icons.check_circle : Icons.error,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                correct ? l10n.checkCorrect : l10n.checkWrong,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openLeaderboard() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => LeaderboardScreen(scores: widget.game.scores),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Sudoku'),
          actions: [
            IconButton(
              key: const ValueKey('theme'),
              tooltip: l10n.theme,
              onPressed: _chooseTheme,
              icon: Icon(switch (widget.themeMode) {
                ThemeMode.system => Icons.brightness_auto,
                ThemeMode.light => Icons.light_mode,
                ThemeMode.dark => Icons.dark_mode,
              }),
            ),
            IconButton(
              key: const ValueKey('undo'),
              tooltip: l10n.undo,
              onPressed: game.canUndo ? game.undo : null,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              key: const ValueKey('new-game'),
              tooltip: l10n.newGame,
              onPressed: _chooseLevel,
              icon: const Icon(Icons.play_circle_outline),
            ),
            // Keeps the bar within a 360dp phone: six icons plus the title
            // overflowed by 44px.
            PopupMenuButton<String>(
              key: const ValueKey('overflow'),
              tooltip: l10n.more,
              onSelected: (value) {
                switch (value) {
                  case 'save':
                    game.saveForLater();
                  case 'check':
                    _check();
                  case 'sos':
                    _sos();
                  case 'saved':
                    _openSavedGames();
                  case 'leaderboard':
                    _openLeaderboard();
                  case 'language':
                    _chooseLanguage();
                  case 'reset':
                    game.reset();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  key: const ValueKey('save-for-later'),
                  value: 'save',
                  enabled: game.canSaveForLater,
                  child: Text(l10n.saveForLater),
                ),
                PopupMenuItem(
                  key: const ValueKey('check'),
                  value: 'check',
                  enabled: game.hasGame && !game.completed,
                  child: Text(l10n.check),
                ),
                PopupMenuItem(
                  key: const ValueKey('sos'),
                  value: 'sos',
                  enabled: game.hasGame && !game.completed,
                  child: Text(l10n.sos),
                ),
                PopupMenuItem(
                  key: const ValueKey('saved-games'),
                  value: 'saved',
                  enabled: game.hasSavedGame,
                  child: Text(
                    game.hasSavedGame
                        ? '${l10n.savedGames} (${game.savedGames.length})'
                        : l10n.savedGames,
                  ),
                ),
                PopupMenuItem(
                  key: const ValueKey('leaderboard'),
                  value: 'leaderboard',
                  child: Text(l10n.leaderboard),
                ),
                PopupMenuItem(
                  key: const ValueKey('language'),
                  value: 'language',
                  child: Text(l10n.language),
                ),
                PopupMenuItem(
                  key: const ValueKey('reset'),
                  value: 'reset',
                  child: Text(l10n.resetGame),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: game.loading
                      ? const Center(child: CircularProgressIndicator())
                      : !game.hasGame
                      ? _NoGame(
                          onNewGame: _chooseLevel,
                          onResume: game.hasSavedGame ? _openSavedGames : null,
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 900,
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: SudokuGrid(game: game),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 600),
                              child: Column(
                                children: [
                                  GameActions(game: game),
                                  const SizedBox(height: 4),
                                  NumberPad(
                                    onDigit: game.input,
                                    completed: {
                                      for (int value = 1; value <= 9; value++)
                                        if (game.isValueCompleted(value)) value,
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  Counters(game: game),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              Positioned.fill(
                child: ConfettiOverlay(trigger: game.completedCount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when no game is running: prompts for a level instead of an inert
/// empty board.
class _NoGame extends StatelessWidget {
  const _NoGame({required this.onNewGame, this.onResume});

  final VoidCallback onNewGame;
  final Future<void> Function()? onResume;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.grid_on, size: 96, color: colors.outline),
          const SizedBox(height: 24),
          if (onResume != null) ...[
            FilledButton.icon(
              key: const ValueKey('resume-empty'),
              onPressed: onResume,
              icon: const Icon(Icons.bookmark_added_outlined),
              label: Text(l10n.resumeSaved),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            key: const ValueKey('new-game-empty'),
            onPressed: onNewGame,
            icon: const Icon(Icons.play_circle_outline),
            label: Text(l10n.newGame),
          ),
        ],
      ),
    );
  }
}
