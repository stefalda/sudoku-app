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

import 'controls.dart' show levelName;
import 'game.dart';
import 'generator.dart';
import 'l10n/app_localizations.dart';
import 'leaderboard.dart' show formatClock, formatDate, formatDuration;

/// The games put aside with "save for later": tap one to resume, trash to drop.
class SavedGamesScreen extends StatelessWidget {
  const SavedGamesScreen({super.key, required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.savedGamesTitle)),
        body: game.savedGames.isEmpty
            ? Center(
                child: Text(
                  l10n.noSavedGames,
                  key: const ValueKey('saved-empty'),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: game.savedGames.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final saved = game.savedGames[index];
                  return ListTile(
                    key: ValueKey('saved-${saved.id}'),
                    leading: MiniBoard(state: saved.state),
                    title: Text(levelName(l10n, Level.fromId(saved.level))),
                    subtitle: Text(
                      '${saved.filled}/81 · ${formatDuration(saved.elapsed)} · '
                      '${formatDate(saved.savedAt)} '
                      '${formatClock(saved.savedAt)}',
                    ),
                    trailing: IconButton(
                      key: ValueKey('delete-${saved.id}'),
                      tooltip: l10n.deleteSaved,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(context, saved),
                    ),
                    onTap: () async {
                      await game.resumeSaved(saved.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                  );
                },
              ),
      ),
    );
  }

  /// Deleting a saved game is not undoable, so ask first.
  Future<void> _confirmDelete(BuildContext context, SavedGame saved) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteSavedTitle),
        content: Text(l10n.deleteSavedConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteSaved),
          ),
        ],
      ),
    );
    if (confirmed == true) await game.deleteSaved(saved.id);
  }
}

/// A tiny 9x9 preview of a saved game: filled cells are drawn as squares.
class MiniBoard extends StatelessWidget {
  const MiniBoard({super.key, required this.state});

  final Map<String, Object?> state;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 40,
      height: 40,
      child: CustomPaint(
        painter: _MiniBoardPainter(state: state, colors: colors),
      ),
    );
  }
}

class _MiniBoardPainter extends CustomPainter {
  _MiniBoardPainter({required this.state, required this.colors});

  final Map<String, Object?> state;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 9;
    final filled = Paint()..color = colors.primary;
    final line = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;
    final grid = state['grid'] as List?;
    if (grid != null) {
      for (int row = 0; row < 9 && row < grid.length; row++) {
        final cells = grid[row] as List;
        for (int col = 0; col < 9 && col < cells.length; col++) {
          final value =
              (cells[col] as Map<String, Object?>)['value'] as int? ?? 0;
          final rect = Rect.fromLTWH(col * cell, row * cell, cell, cell);
          if (value != 0) {
            canvas.drawRect(rect.deflate(0.6), filled);
          }
          canvas.drawRect(rect, line);
        }
      }
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = colors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_MiniBoardPainter oldDelegate) => false;
}
