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
import 'leaderboard.dart' show formatDate, formatDuration;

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
                    leading: const Icon(Icons.bookmark_outline),
                    title: Text(levelName(l10n, Level.fromId(saved.level))),
                    subtitle: Text(
                      '${saved.filled}/81 · ${formatDuration(saved.elapsed)} · '
                      '${formatDate(saved.savedAt)}',
                    ),
                    trailing: IconButton(
                      key: ValueKey('delete-${saved.id}'),
                      tooltip: l10n.deleteSaved,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => game.deleteSaved(saved.id),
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
}
