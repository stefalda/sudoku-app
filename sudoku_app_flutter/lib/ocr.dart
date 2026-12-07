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

/// What a photo gave us: the grid if it could be arranged, and how many digits
/// were seen at all (useful to tell the player why it failed).
typedef PuzzleRead = ({List<int>? grid, int digits});

/// Reads the digits of a sudoku photo and returns the 81 cells (0 = empty).
///
/// [PuzzleRead.grid] is null when the digits cannot be arranged in a 9x9 grid:
/// the caller keeps the photo on screen and lets the player type it in.
Future<PuzzleRead> recognisePuzzle(String imagePath) async {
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
    return (grid: gridFromTokens(tokens), digits: _countDigits(tokens));
  } catch (_) {
    return (grid: null, digits: 0);
  } finally {
    await recogniser.close();
  }
}

/// Digits the recogniser produced, merged tokens counted one by one.
int _countDigits(List<OcrToken> tokens) {
  var count = 0;
  for (final token in tokens) {
    final text = token.text.replaceAll(RegExp(r'\s+'), '');
    if (RegExp(r'^[1-9]+$').hasMatch(text)) count += text.length;
  }
  return count;
}

/// Arranges single digit tokens in a 9x9 grid.
///
/// Photos are rarely straight: the tokens are rotated by a set of candidate
/// angles and the grid that keeps the most digits wins, so a tilted photo is
/// deskewed without warping the image. Tokens that fall outside the lattice are
/// dropped; two different digits in the same cell reject the whole candidate.
List<int>? gridFromTokens(List<OcrToken> tokens) {
  final digits = _digitsFromTokens(tokens);
  if (digits.length < 17) return null;
  final fit = bestFitFor(tokens);
  if (fit == null || fit.placed < 17 || fit.cost > _maxCost) return null;
  return fit.grid;
}

/// Digits far from their cell centres mean a skewed or perspective photo: do
/// not guess a grid that is probably shifted by a row or a column.
const double _maxCost = 0.2;

/// The best lattice found, without the acceptance checks. For tests and for
/// tuning the thresholds against real photos.
@visibleForTesting
({List<int> grid, int placed, double cost, double tilt})? bestFitFor(
  List<OcrToken> tokens,
) {
  final digits = _digitsFromTokens(tokens);
  if (digits.length < 17) return null;
  return _bestFit(digits);
}

List<(int, Offset)> _digitsFromTokens(List<OcrToken> tokens) {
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
  return digits;
}

({List<int> grid, int placed, double cost, double tilt})? _bestFit(
  List<(int, Offset)> digits,
) {
  // A wrong angle can pack more digits into a skewed lattice, so the winner is
  // the tightest lattice that still places most of them, not the fullest one.
  final minimum = math.max(17, digits.length ~/ 2);
  ({List<int> grid, int placed, double cost, double tilt})? best;
  for (final tilt in _tiltCandidates) {
    final fit = _fitGrid(_rotate(digits, tilt));
    if (fit == null || fit.placed < minimum) continue;
    final better = best == null || fit.cost < best.cost;
    if (better) {
      best = (grid: fit.grid, placed: fit.placed, cost: fit.cost, tilt: tilt);
    }
  }
  return best;
}

const double _maxTiltDegrees = 20;

/// 0, ±1.5, ±3, ... degrees: small tilts first, so ties stay upright.
final List<double> _tiltCandidates = [
  0,
  for (double tilt = 1.5; tilt <= _maxTiltDegrees; tilt += 1.5) ...[
    tilt,
    -tilt,
  ],
];

List<(int, Offset)> _rotate(List<(int, Offset)> digits, double degrees) {
  if (degrees == 0) return digits;
  final radians = degrees * math.pi / 180;
  final cos = math.cos(radians);
  final sin = math.sin(radians);
  return [
    for (final (value, center) in digits)
      (
        value,
        Offset(
          center.dx * cos - center.dy * sin,
          center.dx * sin + center.dy * cos,
        ),
      ),
  ];
}

/// A candidate grid plus how well the digits sit in their cells.
class _GridFit {
  _GridFit(this.grid, this.placed, this.cost);

  final List<int> grid;
  final int placed;

  /// Mean distance from a digit to its cell centre, in cell widths.
  final double cost;
}

_GridFit? _fitGrid(List<(int, Offset)> digits) {
  final columns = _AxisClusters.fit([for (final d in digits) d.$2.dx]);
  final rows = _AxisClusters.fit([for (final d in digits) d.$2.dy]);
  if (columns == null || rows == null) return null;

  final grid = List<int>.filled(81, 0);
  final filled = List<bool>.filled(81, false);
  var cost = 0.0;
  for (final (value, center) in digits) {
    final row = rows.indexFor(center.dy);
    final column = columns.indexFor(center.dx);
    if (row == null || column == null) continue;
    final index = row * 9 + column;
    // Two different digits in one cell mean the lattice is wrong.
    if (filled[index] && grid[index] != value) return null;
    grid[index] = value;
    filled[index] = true;
    cost +=
        rows.distanceTo(center.dy, row) + columns.distanceTo(center.dx, column);
  }
  final placed = filled.where((value) => value).length;
  if (placed < 17) return null;
  return _GridFit(grid, placed, cost / placed);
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

  /// Distance to a given centre, in cell widths.
  double distanceTo(double value, int index) =>
      (value - _centers[index]).abs() / _spacing;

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
