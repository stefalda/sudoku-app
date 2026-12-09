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

/// Cell separators: thin lines, thicker (onSurface) every three columns/rows.
Border sudokuCellBorder(ColorScheme colors, int row, int col) {
  final columnSeparator = col == 2 || col == 5;
  final rowSeparator = row == 2 || row == 5;
  return Border(
    right: BorderSide(
      color: columnSeparator ? colors.onSurface : colors.outline,
      width: columnSeparator ? 2 : 1,
    ),
    bottom: BorderSide(
      color: rowSeparator ? colors.onSurface : colors.outline,
      width: rowSeparator ? 2 : 1,
    ),
  );
}

/// The outer frame, drawn above the cells.
BoxDecoration sudokuFrame(ColorScheme colors) =>
    BoxDecoration(border: Border.all(color: colors.onSurface, width: 2));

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
        foregroundDecoration: sudokuFrame(colors),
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
    final background = game.highlighted.contains(row * 9 + col)
        ? colors.tertiaryContainer
        : _isSelected
        ? colors.primaryContainer
        : _isInLine
        ? colors.surfaceContainerHighest
        : colors.surface;
    final border = sudokuCellBorder(colors, row, col);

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
              final index = row * 9 + col;
              final candidates = cell.notes.isNotEmpty
                  ? cell.notes
                  : game.showCandidates
                  ? (game.autoCandidates[index].toList()..sort())
                  : const <int>[];
              final content = cell.value == 0 && candidates.isNotEmpty
                  ? _Notes(
                      notes: candidates,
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
              // A hint pops; a digit typed by the player grows in gently.
              final hinted = game.hinted;
              if (hinted != null && hinted.row == row && hinted.col == col) {
                return _PopIn(
                  key: ValueKey('hint-anim-$row-$col-${game.hintPulse}'),
                  trigger: game.hintPulse,
                  beginScale: 1.6,
                  beginOpacity: 1,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutBack,
                  child: content,
                );
              }
              final entered = game.entered;
              if (entered != null && entered.row == row && entered.col == col) {
                return _PopIn(
                  key: ValueKey('entry-anim-$row-$col-${game.entryPulse}'),
                  trigger: game.entryPulse,
                  beginScale: 0.6,
                  beginOpacity: 0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: content,
                );
              }
              return content;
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

/// Scales (and fades) its child from [beginScale]/[beginOpacity] to 1 whenever
/// [trigger] changes. Explicit controller so the first frame is always the
/// starting value, which `TweenAnimationBuilder` does not guarantee.
class _PopIn extends StatefulWidget {
  const _PopIn({
    super.key,
    required this.trigger,
    required this.beginScale,
    required this.beginOpacity,
    required this.duration,
    required this.curve,
    required this.child,
  });

  final Object trigger;
  final double beginScale;
  final double beginOpacity;
  final Duration duration;
  final Curve curve;
  final Widget child;

  @override
  State<_PopIn> createState() => _PopInState();
}

class _PopInState extends State<_PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _animation = CurvedAnimation(
    parent: _controller,
    curve: widget.curve,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(_PopIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final t = _animation.value;
        return Opacity(
          opacity: widget.beginOpacity + (1 - widget.beginOpacity) * t,
          child: Transform.scale(
            scale: widget.beginScale + (1 - widget.beginScale) * t,
            child: child,
          ),
        );
      },
    );
  }
}
