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

/// History of the games completed, ranked by playing time.
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key, required this.scores});

  final List<Score> scores;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ranked = rankedScores(scores);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.leaderboard)),
      body: ranked.isEmpty
          ? Center(
              child: Text(
                l10n.leaderboardEmpty,
                key: const ValueKey('leaderboard-empty'),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: ranked.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final score = ranked[index];
                return ListTile(
                  leading: const Icon(Icons.emoji_events),
                  title: Text(levelName(l10n, Level.fromId(score.level))),
                  subtitle: Text(
                    '${formatDuration(score.seconds)} · '
                    '${l10n.errors}: ${score.errors} · '
                    '${l10n.hints}: ${score.hints} · '
                    '${formatDate(score.finishedAt)} '
                    '${formatClock(score.finishedAt)}',
                  ),
                );
              },
            ),
    );
  }
}

/// mm:ss, because hours of sudoku are not a thing.
String formatDuration(int seconds) {
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

/// Hour and minute, so the history tells when a game was played, not only when.
String formatClock(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
