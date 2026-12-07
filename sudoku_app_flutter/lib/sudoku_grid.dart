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

class SudokuGrid extends StatelessWidget {
  const SudokuGrid({super.key, required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1,
      // foregroundDecoration paints the frame above the cells; with a normal
      // decoration the cells' backgrounds would cover the top and left edge.
      child: Container(
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: colors.onSurface, width: 2),
        ),
        child: Column(
          children: [
            for (int row = 0; row < 9; row++)
              Expanded(
                child: Row(
                  children: [
                    for (int col = 0; col < 9; col++)
                      Expanded(
                        child: _CellTile(game: game, row: row, col: col),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CellTile extends StatelessWidget {
  const _CellTile({required this.game, required this.row, required this.col});

  final GameController game;
  final int row;
  final int col;

  bool get _isSelected {
    final selected = game.selected;
    return selected != null && selected.row == row && selected.col == col;
  }

  bool get _isInLine {
    final selected = game.selected;
    if (selected == null || _isSelected) return false;
    if (row == selected.row || col == selected.col) return true;
    if (game.isSameSquare(row, col, selected.row, selected.col)) return true;
    final value = game.valueAt(row, col);
    return value != 0 && value == game.valueAt(selected.row, selected.col);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cell = game.grid[row][col];
    final background = _isSelected
        ? colors.primaryContainer
        : _isInLine
        ? colors.surfaceContainerHighest
        : colors.surface;
    // Thin cell lines use the muted outline, the 3x3 separators and the outer
    // frame the full onSurface color, so the block structure reads at a glance
    // on both themes.
    final bool columnSeparator = col == 2 || col == 5;
    final bool rowSeparator = row == 2 || row == 5;
    final border = Border(
      right: BorderSide(
        color: columnSeparator ? colors.onSurface : colors.outline,
        width: columnSeparator ? 2 : 1,
      ),
      bottom: BorderSide(
        color: rowSeparator ? colors.onSurface : colors.outline,
        width: rowSeparator ? 2 : 1,
      ),
    );

    return Semantics(
      button: true,
      selected: _isSelected,
      child: GestureDetector(
        key: ValueKey('cell-$row-$col'),
        behavior: HitTestBehavior.opaque,
        onTap: () => game.select(row, col),
        child: Container(
          decoration: BoxDecoration(color: background, border: border),
          padding: const EdgeInsets.all(1),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.maxWidth;
              final content = cell.value == 0 && cell.notes.isNotEmpty
                  ? _Notes(
                      notes: cell.notes,
                      fontSize: size * 0.22,
                      color: colors.onSurfaceVariant,
                    )
                  : Center(
                      child: Text(
                        cell.value == 0 ? '' : '${cell.value}',
                        style: TextStyle(
                          fontSize: size * 0.5,
                          fontWeight: cell.fixed
                              ? FontWeight.w400
                              : FontWeight.bold,
                          color: cell.invalid
                              ? colors.error
                              : cell.fixed
                              ? colors.onSurface
                              : colors.primary,
                        ),
                      ),
                    );
              // Pop the value that a hint just placed.
              final hinted = game.hinted;
              if (hinted == null || hinted.row != row || hinted.col != col) {
                return content;
              }
              return TweenAnimationBuilder<double>(
                key: ValueKey('hint-anim-$row-$col-${game.hintPulse}'),
                tween: Tween<double>(begin: 1.6, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: content,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes({
    required this.notes,
    required this.fontSize,
    required this.color,
  });

  final List<int> notes;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: fontSize, color: color, height: 1);
    return Column(
      children: [
        for (int row = 0; row < 3; row++)
          Expanded(
            child: Row(
              children: [
                for (int col = 0; col < 3; col++)
                  Expanded(
                    child: Center(
                      child: Text(
                        notes.contains(row * 3 + col + 1)
                            ? '${row * 3 + col + 1}'
                            : '',
                        style: style,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
