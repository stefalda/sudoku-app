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
    count += _digitsOf(token).length;
  }
  return count;
}

/// The digits of a token. On a filled grid the recogniser glues whole rows into
/// words ("6L738", "B3o", "22984"), so letters and separators are dropped.
String _digitsOf(OcrToken token) =>
    token.text.replaceAll(RegExp(r'[^1-9]'), '');

/// Arranges single digit tokens in a 9x9 grid.
///
/// Photos are rarely straight: the tokens are rotated by a set of candidate
/// angles and the grid that keeps the most digits wins, so a tilted photo is
/// deskewed without warping the image. Tokens that fall outside the lattice are
/// dropped; a digit landing on a taken cell is counted as a clash and the grid
/// is refused only when clashes dominate.
List<int>? gridFromTokens(List<OcrToken> tokens) {
  final extracted = _digitsFromTokens(tokens);
  final digits = extracted.digits;
  if (digits.length < 17) return null;
  // Short merges ("42") are normal on printed grids; a page filled in by hand
  // gives mostly longer ones ("738", "1376"), where the split is a guess.
  if (extracted.longMerged > digits.length * 0.4) return null;
  final fit = bestFitFor(tokens);
  if (fit == null || fit.placed < 17 || fit.cost > _maxCost) return null;
  return fit.grid;
}

/// Digits far from their cell centres mean a skewed or perspective photo: do
/// not guess a grid that is probably shifted by a row or a column.
const double _maxCost = 0.35;

/// The best lattice found, without the acceptance checks. For tests and for
/// tuning the thresholds against real photos.
@visibleForTesting
({List<int> grid, int placed, double cost, double tilt})? bestFitFor(
  List<OcrToken> tokens,
) {
  final extracted = _digitsFromTokens(tokens);
  final digits = extracted.digits;
  if (digits.length < 17) return null;
  // Short merges ("42") are normal on printed grids; a page filled in by hand
  // gives mostly longer ones ("738", "1376"), where the split is a guess.
  if (extracted.longMerged > digits.length * 0.4) return null;
  return _bestFit(digits);
}

({List<(int, Offset)> digits, int longMerged}) _digitsFromTokens(
  List<OcrToken> tokens,
) {
  final digits = <(int, Offset)>[];
  var longMerged = 0;
  for (final token in tokens) {
    final text = _digitsOf(token);
    if (text.isEmpty) continue;
    final box = token.box;
    if (text.length == 1) {
      digits.add((int.parse(text), token.center));
      continue;
    }
    if (box == null || box.width <= 0) continue;
    // A recogniser that glues a whole row (or a line of prose) into one token
    // cannot be trusted: keep short merges ("42", "426"), drop the rest.
    if (text.length > 4) continue;
    if (text.length > 2) longMerged += text.length;
    final step = box.width / text.length;
    for (int i = 0; i < text.length; i++) {
      digits.add((
        int.parse(text[i]),
        Offset(box.left + step * (i + 0.5), token.center.dy),
      ));
    }
  }
  return (digits: digits, longMerged: longMerged);
}

({List<int> grid, int placed, double cost, double tilt})? _bestFit(
  List<(int, Offset)> digits,
) {
  // A wrong angle can pack more digits into a skewed lattice, so the winner is
  // the one with fewer clashes and then the tightest lattice, among those that
  // still place most of the digits.
  final minimum = math.max(17, digits.length ~/ 2);
  ({List<int> grid, int placed, double cost, double tilt})? best;
  for (final tilt in _tiltCandidates) {
    final fit = _fitGrid(_rotate(digits, tilt));
    if (fit == null || fit.placed < minimum) continue;
    final better =
        best == null ||
        fit.cost < best.cost ||
        (fit.cost == best.cost && fit.placed > best.placed);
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
  _GridFit(this.grid, this.placed, this.cost, this.conflicts);

  final List<int> grid;
  final int placed;
  final int conflicts;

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
  var conflicts = 0;
  for (final (value, center) in digits) {
    final row = rows.indexFor(center.dy);
    final column = columns.indexFor(center.dx);
    if (row == null || column == null) continue;
    final index = row * 9 + column;
    if (filled[index] && grid[index] != value) {
      // Noise from the page (page numbers, text) can land on a taken cell:
      // keep the first digit and count the clash.
      conflicts++;
      continue;
    }
    grid[index] = value;
    filled[index] = true;
    cost +=
        rows.distanceTo(center.dy, row) + columns.distanceTo(center.dx, column);
  }
  final placed = filled.where((value) => value).length;
  if (placed < 17) return null;
  if (conflicts > placed * 0.25) return null;
  return _GridFit(grid, placed, cost / placed, conflicts);
}

/// Nine lines of digits on one axis: found as the densest comb of equally
/// spaced lines, then refined by least squares.
class _AxisClusters {
  _AxisClusters(this._centers, this._spacing);

  final List<double> _centers;
  final double _spacing;

  static _AxisClusters? fit(List<double> values) {
    if (values.length < 17) return null;
    final sorted = [...values]..sort();
    // Outliers (page numbers, other puzzles) must not stretch the lattice: the
    // useful spread comes from the 10th and 90th percentile, and nine cells
    // cover between a sixth and a twelfth of it.
    final spread = _percentile(sorted, 0.9) - _percentile(sorted, 0.1);
    if (spread <= 0) return null;

    // Comb search: the densest set of 9 evenly spaced lines wins, so text and
    // digits from the rest of the page are simply left out.
    var spacing = spread / 8;
    var anchor = sorted.first;
    var mostInliers = 0;
    for (int step = 0; step <= 24; step++) {
      final candidate = spread / 12 + (spread / 6 - spread / 12) * step / 24;
      final tolerance = candidate * 0.35;
      for (final line in sorted) {
        var inliers = 0;
        for (final value in sorted) {
          final index = ((value - line) / candidate).round();
          if (index.abs() > 8) continue;
          if ((value - (line + index * candidate)).abs() > tolerance) continue;
          inliers++;
        }
        // Ties go to the widest comb: a finer spacing always claims every
        // digit (two cells wide still lines up), the coarser one is the grid.
        if (inliers > mostInliers ||
            (inliers == mostInliers && candidate > spacing)) {
          mostInliers = inliers;
          spacing = candidate;
          anchor = line;
        }
      }
    }
    if (mostInliers < 17) return null;

    // Refine spacing and position with least squares over the digits that fit.
    for (int iteration = 0; iteration < 8; iteration++) {
      var count = 0;
      var meanIndex = 0.0;
      var meanValue = 0.0;
      for (final value in sorted) {
        final index = ((value - anchor) / spacing).round();
        if (index.abs() > 9) continue;
        if ((value - (anchor + index * spacing)).abs() > spacing * 0.35) {
          continue;
        }
        count++;
        meanIndex += index;
        meanValue += value;
      }
      if (count < 17) return null;
      meanIndex /= count;
      meanValue /= count;
      var covariance = 0.0;
      var variance = 0.0;
      for (final value in sorted) {
        final index = ((value - anchor) / spacing).round();
        if (index.abs() > 9) continue;
        if ((value - (anchor + index * spacing)).abs() > spacing * 0.35) {
          continue;
        }
        covariance += (index - meanIndex) * (value - meanValue);
        variance += (index - meanIndex) * (index - meanIndex);
      }
      if (variance == 0) return null;
      final slope = covariance / variance;
      if (slope.abs() < 1) return null;
      spacing = slope.abs();
      anchor = meanValue - meanIndex * slope;
    }

    // Pick the nine consecutive lines that hold most digits: the grid may sit
    // between lines of text.
    final counts = <int, int>{};
    for (final value in sorted) {
      final index = ((value - anchor) / spacing).round();
      if ((value - (anchor + index * spacing)).abs() > spacing * 0.35) {
        continue;
      }
      counts[index] = (counts[index] ?? 0) + 1;
    }
    var bestStart = 0;
    var bestCount = 0;
    for (final start in counts.keys) {
      var total = 0;
      for (int i = 0; i < 9; i++) {
        total += counts[start + i] ?? 0;
      }
      if (total > bestCount) {
        bestCount = total;
        bestStart = start;
      }
    }
    if (bestCount < 17) return null;

    final first = anchor + bestStart * spacing;
    return _AxisClusters([
      for (int i = 0; i < 9; i++) first + i * spacing,
    ], spacing);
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

  static double _percentile(List<double> sorted, double fraction) =>
      sorted[((sorted.length - 1) * fraction).round()];
}
