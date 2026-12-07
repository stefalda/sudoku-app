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
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// OCR is only available where ML Kit runs.
bool get ocrSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// One recognised piece of text, with its box in the image.
class OcrToken {
  const OcrToken(this.text, this.center, {this.box});

  final String text;
  final Offset center;

  /// The box is needed to split digits the recogniser merged into one token.
  final Rect? box;
}

/// Reads the digits of a sudoku photo and returns the 81 cells (0 = empty).
///
/// Returns null when the digits cannot be arranged in a 9x9 grid: the caller
/// keeps the photo on screen and lets the player type the puzzle in.
Future<List<int>?> recognisePuzzle(String imagePath) async {
  final recogniser = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final image = InputImage.fromFilePath(imagePath);
    final result = await recogniser.processImage(image);
    final tokens = <OcrToken>[];
    for (final block in result.blocks) {
      for (final line in block.lines) {
        for (final element in line.elements) {
          final box = element.boundingBox;
          tokens.add(
            OcrToken(
              element.text,
              Offset(box.center.dx, box.center.dy),
              box: box,
            ),
          );
        }
      }
    }
    return gridFromTokens(tokens);
  } catch (_) {
    return null;
  } finally {
    await recogniser.close();
  }
}

/// Arranges single digit tokens in a 9x9 grid.
///
/// The digits of a column share roughly the same x, so both axes are clustered
/// into nine groups with a 1D k-means; each token lands in the cell of its row
/// and column cluster.
List<int>? gridFromTokens(List<OcrToken> tokens) {
  final digits = <(int, Offset)>[];
  for (final token in tokens) {
    final text = token.text.replaceAll(RegExp(r'\s+'), '');
    if (!RegExp(r'^[1-9]+$').hasMatch(text)) continue;
    final box = token.box;
    if (text.length == 1) {
      digits.add((int.parse(text), token.center));
      continue;
    }
    if (box == null || box.width <= 0) continue;
    // Digits the recogniser merged ("426", "9 7 5"): spread them over the box
    // they occupy, the lattice check will drop the ones that do not fit.
    final step = box.width / text.length;
    for (int i = 0; i < text.length; i++) {
      digits.add((
        int.parse(text[i]),
        Offset(box.left + step * (i + 0.5), token.center.dy),
      ));
    }
  }
  if (digits.length < 17) return null;

  final columns = _AxisClusters.fit([for (final d in digits) d.$2.dx]);
  final rows = _AxisClusters.fit([for (final d in digits) d.$2.dy]);
  if (columns == null || rows == null) return null;

  final grid = List<int>.filled(81, 0);
  final filled = List<bool>.filled(81, false);
  for (final (value, center) in digits) {
    final row = rows.indexFor(center.dy);
    final column = columns.indexFor(center.dx);
    if (row == null || column == null) return null;
    final index = row * 9 + column;
    if (filled[index] && grid[index] != value) return null;
    grid[index] = value;
    filled[index] = true;
  }
  return grid;
}

/// Nine evenly spaced centres, refined by k-means.
class _AxisClusters {
  _AxisClusters(this._centers, this._spacing);

  final List<double> _centers;
  final double _spacing;

  static _AxisClusters? fit(List<double> values) {
    final min = values.reduce(math.min);
    final max = values.reduce(math.max);
    final spacing = (max - min) / 8;
    if (spacing <= 0) return null;

    final centers = [for (int i = 0; i < 9; i++) min + spacing * i];
    for (int iteration = 0; iteration < 20; iteration++) {
      final sums = List<double>.filled(9, 0);
      final counts = List<int>.filled(9, 0);
      for (final value in values) {
        final nearest = _nearest(centers, value);
        sums[nearest] += value;
        counts[nearest]++;
      }
      for (int i = 0; i < 9; i++) {
        if (counts[i] > 0) centers[i] = sums[i] / counts[i];
      }
    }
    return _AxisClusters(centers, spacing);
  }

  int? indexFor(double value) {
    final nearest = _nearest(_centers, value);
    // A digit must sit near its column, otherwise the grid is skewed.
    if ((value - _centers[nearest]).abs() > _spacing * 0.5) return null;
    return nearest;
  }

  static int _nearest(List<double> centers, double value) {
    var best = 0;
    var bestDistance = double.infinity;
    for (int i = 0; i < centers.length; i++) {
      final distance = (value - centers[i]).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    return best;
  }
}
