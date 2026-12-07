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
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'game.dart';
import 'generator.dart';
import 'l10n/app_localizations.dart';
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

Future<Uint8List?> pickPuzzlePhoto(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 2000,
    imageQuality: 90,
  );
  return file?.readAsBytes();
}

/// Type in an existing puzzle (or keep a photo of it on screen) and play it.
class PuzzleEntryScreen extends StatefulWidget {
  const PuzzleEntryScreen({
    super.key,
    required this.game,
    this.checker = checkPuzzle,
    this.photoPicker = pickPuzzlePhoto,
  });

  final GameController game;
  final PuzzleChecker checker;
  final Future<Uint8List?> Function(ImageSource source) photoPicker;

  @override
  State<PuzzleEntryScreen> createState() => _PuzzleEntryScreenState();
}

class _PuzzleEntryScreenState extends State<PuzzleEntryScreen> {
  final List<TextEditingController> _controllers = List.generate(
    81,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _nodes = List.generate(81, (_) => FocusNode());

  Uint8List? _photo;
  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  List<int> get _digits => [
    for (final controller in _controllers) int.tryParse(controller.text) ?? 0,
  ];

  void _fill(List<int> digits) {
    for (int i = 0; i < _controllers.length; i++) {
      final value = i < digits.length ? digits[i] : 0;
      _controllers[i].text = value == 0 ? '' : '$value';
    }
    setState(() => _error = null);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = parsePuzzleText(data?.text ?? '');
    if (digits.isEmpty) return;
    _fill(digits.take(81).toList());
  }

  void _clear() => _fill(const []);

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final bytes = await widget.photoPicker(source);
      if (bytes == null || !mounted) return;
      setState(() => _photo = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).photo)),
      );
    }
  }

  Future<void> _play() async {
    final l10n = AppLocalizations.of(context);
    final digits = _digits;
    if (!digits.any((value) => value != 0)) {
      setState(() => _error = l10n.puzzleEmpty);
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    final result = await widget.checker(digits);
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
    await widget.game.startFromPuzzle(digits, result.solution);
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
              Row(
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
                    onPressed: _clear,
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
                  const Spacer(),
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
              if (_photo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: GestureDetector(
                    onTap: () => _showPhoto(context),
                    child: SizedBox(
                      height: 120,
                      child: Image.memory(_photo!, fit: BoxFit.contain),
                    ),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: AspectRatio(aspectRatio: 1, child: _entryGrid()),
                  ),
                ),
              ),
            ],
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
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: sudokuCellBorder(colors, row, col),
      ),
      child: Center(
        child: TextField(
          key: ValueKey('puzzle-$row-$col'),
          controller: _controllers[index],
          focusNode: _nodes[index],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[1-9]')),
            LengthLimitingTextInputFormatter(1),
          ],
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colors.primary,
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            isCollapsed: true,
            counterText: '',
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (value) {
            if (value.isNotEmpty && index < 80) {
              _nodes[index + 1].requestFocus();
            }
          },
        ),
      ),
    );
  }

  void _showPhoto(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: InteractiveViewer(maxScale: 4, child: Image.memory(_photo!)),
      ),
    );
  }
}
