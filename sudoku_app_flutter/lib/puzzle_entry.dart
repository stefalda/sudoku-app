/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'controls.dart';
import 'game.dart';
import 'generator.dart';
import 'l10n/app_localizations.dart';
import 'ocr.dart';
import 'sudoku_grid.dart';

/// Reads digits from pasted text: 1-9 are values, 0 and '.' are empty cells;
/// anything else, spaces included, is ignored.
List<int> parsePuzzleText(String text) {
  final digits = <int>[];
  for (final rune in text.runes) {
    if (rune >= 0x31 && rune <= 0x39) {
      digits.add(rune - 0x30);
    } else if (rune == 0x30 || rune == 0x2e) {
      digits.add(0);
    }
  }
  return digits;
}

Future<XFile?> pickPuzzlePhoto(ImageSource source) =>
    ImagePicker().pickImage(source: source, maxWidth: 2000, imageQuality: 90);

/// Reads the digits from a photo; null grid when OCR is not available or fails.
typedef PuzzleReader = Future<PuzzleRead> Function(String imagePath);

/// Type in an existing puzzle (or keep a photo of it on screen) and play it.
/// Input works like the game: tap a cell, then the number pad below.
class PuzzleEntryScreen extends StatefulWidget {
  const PuzzleEntryScreen({
    super.key,
    required this.game,
    this.checker = checkPuzzle,
    this.photoPicker = pickPuzzlePhoto,
    this.reader,
  });

  final GameController game;
  final PuzzleChecker checker;
  final Future<XFile?> Function(ImageSource source) photoPicker;

  /// Injected by tests; null means "use ML Kit when the platform has it".
  final PuzzleReader? reader;

  @override
  State<PuzzleEntryScreen> createState() => _PuzzleEntryScreenState();
}

class _PuzzleEntryScreenState extends State<PuzzleEntryScreen> {
  final List<int> _digits = List<int>.filled(81, 0);
  final GlobalKey _photoKey = GlobalKey();

  ({int row, int col})? _selected;
  Uint8List? _photo;
  bool _checking = false;
  String? _error;
  String? _notice;

  /// Photo drawn under the grid, so the recognised digits can be checked
  /// against the picture cell by cell.
  double _photoOpacity = 0.55;
  bool _movingPhoto = false;

  /// null = detect the level from the puzzle with qqwing.
  Level? _level;

  static const List<double> _opacities = [0.35, 0.55, 0.8, 0];

  void _select(int row, int col) {
    setState(() {
      _selected = (row: row, col: col);
      _error = null;
    });
  }

  void _fill(List<int> digits) {
    setState(() {
      for (int i = 0; i < _digits.length; i++) {
        _digits[i] = i < digits.length ? digits[i] : 0;
      }
      _selected = null;
      _error = null;
    });
  }

  void _place(int value) {
    final selected = _selected;
    if (selected == null) return;
    final index = selected.row * 9 + selected.col;
    setState(() {
      _digits[index] = value;
      _error = null;
      // Move to the next cell, so a puzzle can be typed quickly.
      if (value != 0 && index < 80) {
        _selected = (row: (index + 1) ~/ 9, col: (index + 1) % 9);
      }
    });
  }

  void _erase() {
    _place(0);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = parsePuzzleText(data?.text ?? '');
    if (digits.isEmpty) return;
    _fill(digits.take(81).toList());
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final l10n = AppLocalizations.of(context);
    final XFile? file;
    try {
      file = await widget.photoPicker(source);
    } catch (_) {
      if (!mounted) return;
      setState(() => _notice = l10n.ocrFailed);
      return;
    }
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photo = bytes;
      _photoOpacity = 0.55;
    });

    final reader = widget.reader;
    if (reader == null && !ocrSupported) return;
    await _applyRead(await (reader ?? recognisePuzzle)(file.path));
  }

  Future<void> _applyRead(PuzzleRead read) async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final grid = read.grid;
    if (grid == null) {
      setState(() => _notice = l10n.ocrFailedCount(read.digits));
      return;
    }
    _fill(grid);
    setState(() => _notice = l10n.ocrReview);
  }

  /// Re-reads only the part of the photo framed in the grid area, so the player
  /// can zoom on a single puzzle (or on a page with several).
  Future<void> _rereadPhoto() async {
    if (_photo == null || widget.reader == null && !ocrSupported) return;
    final l10n = AppLocalizations.of(context);
    // Capture at full opacity; the overlay is only a viewing aid.
    final opacity = _photoOpacity;
    if (opacity != 1) {
      setState(() => _photoOpacity = 1);
      await WidgetsBinding.instance.endOfFrame;
    }
    final boundary =
        _photoKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    ByteData? data;
    if (boundary != null) {
      final image = await boundary.toImage(pixelRatio: 3);
      data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
    }
    if (!mounted) return;
    if (opacity != 1) setState(() => _photoOpacity = opacity);
    if (data == null) {
      setState(() => _notice = l10n.ocrFailed);
      return;
    }
    final file = File(
      '${Directory.systemTemp.path}/grid-'
      '${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(data.buffer.asUint8List());
    final reader = widget.reader ?? recognisePuzzle;
    await _applyRead(await reader(file.path));
  }

  Future<void> _play() async {
    final l10n = AppLocalizations.of(context);
    if (!_digits.any((value) => value != 0)) {
      setState(() => _error = l10n.puzzleEmpty);
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    final result = await widget.checker(List<int>.of(_digits));
    if (!mounted) return;
    setState(() => _checking = false);
    if (!result.solvable) {
      setState(() => _error = l10n.puzzleNotSolvable);
      return;
    }
    if (!result.unique) {
      setState(() => _error = l10n.puzzleNotUnique);
      return;
    }
    await widget.game.startFromPuzzle(
      List<int>.of(_digits),
      result.solution,
      level: _level ?? levelFor(result.difficulty),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.insertPuzzle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // A Wrap, not a Row: five buttons plus Play overflow a 360dp
              // phone (the AppBar already taught us that).
              Wrap(
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    key: const ValueKey('paste'),
                    tooltip: l10n.paste,
                    onPressed: _paste,
                    icon: const Icon(Icons.content_paste),
                  ),
                  IconButton(
                    key: const ValueKey('clear'),
                    tooltip: l10n.clear,
                    onPressed: _selected == null ? null : _erase,
                    icon: const Icon(Icons.backspace_outlined),
                  ),
                  PopupMenuButton<ImageSource>(
                    key: const ValueKey('photo'),
                    tooltip: l10n.photo,
                    icon: const Icon(Icons.photo_camera_outlined),
                    onSelected: _pickPhoto,
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: ImageSource.camera,
                        child: Text('Camera'),
                      ),
                      PopupMenuItem(
                        value: ImageSource.gallery,
                        child: Text('Gallery'),
                      ),
                    ],
                  ),
                  if (_photo != null) ...[
                    IconButton(
                      key: const ValueKey('move-photo'),
                      tooltip: l10n.movePhoto,
                      isSelected: _movingPhoto,
                      selectedIcon: const Icon(Icons.check_box_outlined),
                      onPressed: () =>
                          setState(() => _movingPhoto = !_movingPhoto),
                      icon: const Icon(Icons.open_with),
                    ),
                    IconButton(
                      key: const ValueKey('reread'),
                      tooltip: l10n.readGrid,
                      onPressed: _rereadPhoto,
                      icon: const Icon(Icons.document_scanner_outlined),
                    ),
                    IconButton(
                      key: const ValueKey('photo-opacity'),
                      tooltip: l10n.photoOpacity,
                      onPressed: () => setState(() {
                        final index = _opacities.indexOf(_photoOpacity);
                        _photoOpacity =
                            _opacities[(index + 1) % _opacities.length];
                      }),
                      icon: const Icon(Icons.opacity),
                    ),
                  ],
                  DropdownButton<Level?>(
                    key: const ValueKey('level-picker'),
                    value: _level,
                    underline: const SizedBox.shrink(),
                    onChanged: (level) => setState(() => _level = level),
                    items: [
                      DropdownMenuItem<Level?>(
                        value: null,
                        child: Text(
                          '${l10n.difficulty}: ${l10n.difficultyAuto}',
                        ),
                      ),
                      for (final level in Level.values)
                        if (level != Level.custom)
                          DropdownMenuItem<Level?>(
                            value: level,
                            child: Text(levelName(l10n, level)),
                          ),
                    ],
                  ),
                  FilledButton.icon(
                    key: const ValueKey('play'),
                    onPressed: _checking ? null : _play,
                    icon: _checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.play_arrow),
                    label: Text(l10n.play),
                  ),
                ],
              ),
              if (_error != null || _notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error ?? _notice!,
                    key: const ValueKey('entry-message'),
                    style: TextStyle(
                      color: _error != null
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_photo != null) _photoLayer(),
                          IgnorePointer(
                            ignoring: _movingPhoto,
                            child: _entryGrid(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: NumberPad(onDigit: _place),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoLayer() {
    return Opacity(
      key: const ValueKey('photo-overlay'),
      opacity: _photoOpacity,
      child: RepaintBoundary(
        key: _photoKey,
        child: ClipRect(
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 5,
            child: Image.memory(_photo!, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }

  Widget _entryGrid() {
    final colors = Theme.of(context).colorScheme;
    return Container(
      foregroundDecoration: sudokuFrame(colors),
      child: Column(
        children: [
          for (int row = 0; row < 9; row++)
            Expanded(
              child: Row(
                children: [
                  for (int col = 0; col < 9; col++)
                    Expanded(child: _entryCell(colors, row, col)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _entryCell(ColorScheme colors, int row, int col) {
    final index = row * 9 + col;
    final value = _digits[index];
    final selected = _selected;
    final isSelected =
        selected != null && selected.row == row && selected.col == col;
    return GestureDetector(
      key: ValueKey('puzzle-cell-$row-$col'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _select(row, col),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primaryContainer.withValues(alpha: 0.8)
              : colors.surface.withValues(alpha: 0.55),
          border: sudokuCellBorder(colors, row, col),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: Text(
              value == 0 ? '' : '$value',
              style: TextStyle(
                fontSize: constraints.maxWidth * 0.5,
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
