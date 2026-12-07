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

import 'game.dart';
import 'generator.dart';
import 'l10n/app_localizations.dart';

String levelName(AppLocalizations l10n, Level level) => switch (level) {
  Level.easy => l10n.levelEasy,
  Level.medium => l10n.levelMedium,
  Level.hard => l10n.levelHard,
  Level.veryHard => l10n.levelVeryHard,
  Level.expert => l10n.levelExpert,
  Level.custom => l10n.levelCustom,
};

/// Notes / erase / hint buttons plus the current difficulty.
class GameActions extends StatelessWidget {
  const GameActions({super.key, required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        IconButton(
          key: const ValueKey('notes'),
          tooltip: l10n.editMode,
          onPressed: game.toggleNotes,
          icon: Icon(Icons.edit, color: game.notesMode ? colors.error : null),
        ),
        IconButton(
          key: const ValueKey('erase'),
          tooltip: l10n.delete,
          onPressed: () => game.input(0),
          icon: const Icon(Icons.delete_outline),
        ),
        IconButton(
          key: const ValueKey('hint'),
          tooltip: l10n.hintsTitle,
          onPressed: game.canHint ? game.hint : null,
          icon: const Icon(Icons.help_outline),
        ),
        const Spacer(),
        Text(
          '${l10n.difficulty}: ${levelName(l10n, game.level)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

/// 1-9 keypad. Values in [completed] are hidden, like the numbers already
/// placed nine times in the game.
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.onDigit,
    this.completed = const <int>{},
  });

  final ValueChanged<int> onDigit;
  final Set<int> completed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (int value = 1; value <= 9; value++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _padButton(context, value, colors),
            ),
          ),
      ],
    );
  }

  Widget _padButton(BuildContext context, int value, ColorScheme colors) {
    final available = !completed.contains(value);
    return IgnorePointer(
      ignoring: !available,
      child: Opacity(
        opacity: available ? 1 : 0,
        child: SizedBox(
          height: 48,
          child: OutlinedButton(
            key: ValueKey('pad-$value'),
            onPressed: () => onDigit(value),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: colors.surfaceContainerHighest,
              side: BorderSide(color: colors.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            child: Text(
              '$value',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Counters extends StatelessWidget {
  const Counters({super.key, required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('${l10n.hints}: ${game.hints}', style: style),
        const SizedBox(width: 24),
        Text('${l10n.errors}: ${game.errors}', style: style),
      ],
    );
  }
}

sealed class LevelChoice {
  const LevelChoice();
}

class LevelPicked extends LevelChoice {
  const LevelPicked(this.level);
  final Level level;
}

class ResumeSaved extends LevelChoice {
  const ResumeSaved();
}

class InsertPuzzle extends LevelChoice {
  const InsertPuzzle();
}

Future<LevelChoice?> showLevelDialog(
  BuildContext context, {
  bool canResume = false,
}) {
  final l10n = AppLocalizations.of(context);
  Widget option(Key key, Widget button) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: SizedBox(key: key, width: double.infinity, child: button),
  );
  return showDialog<LevelChoice>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.newGameTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canResume)
            option(
              const ValueKey('resume-saved'),
              FilledButton(
                onPressed: () => Navigator.pop(context, const ResumeSaved()),
                child: Text(l10n.resumeSaved),
              ),
            ),
          for (final level in Level.values.where((l) => l != Level.custom))
            option(
              ValueKey('level-${level.id}'),
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context, LevelPicked(level)),
                child: Text(levelName(l10n, level)),
              ),
            ),
          option(
            const ValueKey('insert-puzzle'),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, const InsertPuzzle()),
              child: Text(l10n.insertPuzzle),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
      ],
    ),
  );
}
