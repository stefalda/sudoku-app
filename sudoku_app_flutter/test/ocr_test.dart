/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/ocr.dart';

const String puzzle =
    '530070000600195000098000060800060003400803001700020006060000280000419000000080079';

/// Tokens laid out like a photo: 9 columns and rows of 40px cells, with some
/// jitter and noise from the OCR.
List<OcrToken> tokensFor(
  String board, {
  bool withNoise = false,
  double tiltDegrees = 0,
}) {
  final tokens = <OcrToken>[];
  final radians = tiltDegrees * math.pi / 180;
  final cos = math.cos(radians);
  final sin = math.sin(radians);
  for (int i = 0; i < 81; i++) {
    final value = int.parse(board[i]);
    if (value == 0) continue;
    final row = i ~/ 9, col = i % 9;
    // Slight jitter on every axis, like a real photo.
    final jitter = ((i % 3) - 1) * 2.0;
    final x = 100 + col * 40.0 + jitter;
    final y = 50 + row * 40.0;
    tokens.add(
      OcrToken('$value', Offset(x * cos - y * sin, x * sin + y * cos)),
    );
  }
  if (withNoise) {
    tokens.addAll(const [
      OcrToken('0', Offset(10, 10)),
      OcrToken('12', Offset(500, 500)),
      OcrToken('Sudoku', Offset(300, 5)),
    ]);
  }
  return tokens;
}

void main() {
  test('rebuilds the grid from recognised digits', () {
    final grid = gridFromTokens(tokensFor(puzzle, withNoise: true));
    expect(grid, isNotNull);
    expect(grid!.join(), puzzle.split('').map(int.parse).join());
  });

  test('accepts tokens in any order', () {
    final tokens = tokensFor(puzzle)..shuffle();
    expect(
      gridFromTokens(tokens)!.join(),
      puzzle.split('').map(int.parse).join(),
    );
  });

  test('deskews a tilted photo', () {
    for (final tilt in [3.0, 8.0, -12.0, 18.0]) {
      final grid = gridFromTokens(tokensFor(puzzle, tiltDegrees: tilt));
      expect(
        grid?.join(),
        puzzle.split('').map(int.parse).join(),
        reason: 'tilt $tilt',
      );
    }
  });

  test('needs enough digits to guess the grid', () {
    expect(gridFromTokens(tokensFor(puzzle).take(10).toList()), isNull);
  });

  test('gives up when a digit is far from every column', () {
    final tokens = tokensFor(puzzle)
      ..add(const OcrToken('7', Offset(160, 900)));
    expect(gridFromTokens(tokens), isNull);
  });
}
