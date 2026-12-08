/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/sos.dart';

const String solved =
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

List<int> board(String s) => [for (final c in s.split('')) int.parse(c)];

void main() {
  test('candidates ignore the digits of row, column and box', () {
    final values = board(solved);
    final candidates = candidatesFor(values);
    expect(candidates[0], isEmpty); // filled cell
    values[0] = 0;
    final empty = candidatesFor(values);
    expect(empty[0], {5});
  });

  test('finds a naked single in a solved grid with one hole', () {
    final values = board(solved);
    values[40] = 0; // only one digit can go back
    final hint = findHint(values);
    expect(hint, isA<SosNakedSingle>());
    final single = hint! as SosNakedSingle;
    expect((single.row, single.col, single.value), (4, 4, 5));
  });

  test('finds a hidden single when no cell has a single candidate', () {
    final values = List<int>.filled(81, 0);
    final candidates = List<Set<int>>.generate(81, (_) => <int>{});
    candidates[0] = {1, 2};
    candidates[1] = {2, 3};

    expect(nakedSingleFor(candidates, values), isNull);
    final hint = hiddenSingleFor(candidates, values);

    expect(hint, isA<SosHiddenSingle>());
    final single = hint! as SosHiddenSingle;
    expect((single.row, single.col, single.value), (0, 0, 1));
    expect(single.unit, SosUnit.row);
  });

  test('finds an X-Wing and lists the candidates it removes', () {
    // Digit 5 can only go in columns 2 and 6 of rows 0 and 4; it is also a
    // candidate in those columns on rows 2 and 6, where it can be removed.
    final values = List<int>.filled(81, 0);
    final candidates = List<Set<int>>.generate(81, (_) => <int>{});
    for (final (row, col) in [(0, 2), (0, 6), (4, 2), (4, 6), (2, 2), (6, 6)]) {
      candidates[row * 9 + col] = {5};
    }

    final hint = xWingFor(candidates, values);

    expect(hint, isNotNull);
    expect(hint!.value, 5);
    expect(hint.byRows, isTrue);
    expect((hint.first, hint.second), (0, 4));
    expect(hint.eliminations, containsAll([(2, 2), (6, 6)]));
  });
}
