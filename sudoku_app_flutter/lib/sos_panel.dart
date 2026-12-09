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
import 'l10n/app_localizations.dart';
import 'sos_text.dart';

/// The SOS suggestion in a window the player can drag around, so it does not
/// hide the grid and the game stays playable behind it.
class SosPanel extends StatefulWidget {
  const SosPanel({super.key, required this.game, required this.onClose});

  final GameController game;
  final VoidCallback onClose;

  @override
  State<SosPanel> createState() => _SosPanelState();
}

class _SosPanelState extends State<SosPanel> {
  static const double _width = 320;
  static const double _height = 240;

  Offset? _offset;

  Offset _clamp(Offset offset, Size screen) => Offset(
    offset.dx.clamp(8, screen.width - _width - 8),
    offset.dy.clamp(8, screen.height - _height - 8),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final hint = widget.game.sosHint;
    // Start over the board, on the left, clear of the keypad.
    final offset = _clamp(_offset ?? Offset(16, screen.height * 0.2), screen);

    return Positioned(
      left: offset.dx,
      top: offset.dy,
      child: GestureDetector(
        onPanUpdate: (details) =>
            setState(() => _offset = _clamp(offset + details.delta, screen)),
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(16),
          color: colors.surfaceContainerHigh,
          child: Container(
            width: _width,
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.drag_indicator,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        hint == null ? l10n.sosTitle : sosTitle(hint, l10n),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('sos-close'),
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.sosClose,
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  hint == null ? l10n.sosNone : sosDescription(hint, l10n),
                  key: const ValueKey('sos-text'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (hint != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    sosAction(hint, l10n) ?? '',
                    key: const ValueKey('sos-action'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.sosCandidates(sosCandidatesOf(hint, widget.game)),
                    key: const ValueKey('sos-candidates'),
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
