/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 * Copyright (C) 2007 Jacques Bensimon (jacques@ipm.com)
 * Copyright (C) 2007 Joel Yarde (joel.yarde - gmail.com)
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along
 * with this program; if not, write to the Free Software Foundation, Inc.,
 * 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
 */

enum Action { none, generate, solve }

enum Difficulty {
  unknown('Unknown'),
  simple('Simple'),
  easy('Easy'),
  intermediate('Intermediate'),
  expert('Expert');

  const Difficulty(this._name);

  final String _name;

  String getName() => _name;

  static Difficulty? parse(String? s) {
    if (s == null) return null;
    switch (s.toUpperCase()) {
      case 'UNKNOWN':
        return unknown;
      case 'SIMPLE':
        return simple;
      case 'EASY':
        return easy;
      case 'INTERMEDIATE':
        return intermediate;
      case 'EXPERT':
        return expert;
    }
    return null;
  }
}

enum Symmetry {
  none('None'),
  rotate90('Rotate90'),
  rotate180('Rotate180'),
  mirror('Mirror'),
  flip('Flip'),
  random('Random');

  const Symmetry(this._name);

  final String _name;

  String getName() => _name;

  static Symmetry? parse(String? s) {
    if (s == null) return null;
    switch (s.toUpperCase()) {
      case 'NONE':
        return none;
      case 'ROTATE90':
        return rotate90;
      case 'ROTATE180':
        return rotate180;
      case 'MIRROR':
        return mirror;
      case 'FLIP':
        return flip;
      case 'RANDOM':
        return random;
    }
    return null;
  }
}

enum PrintStyle { oneLine, compact, readable, csv }

enum LogType {
  given('Mark given'),
  single('Mark only possibility for cell'),
  hiddenSingleRow('Mark single possibility for value in row'),
  hiddenSingleColumn('Mark single possibility for value in column'),
  hiddenSingleSection('Mark single possibility for value in section'),
  guess('Mark guess (start round)'),
  rollback('Roll back round'),
  nakedPairRow('Remove possibilities for naked pair in row'),
  nakedPairColumn('Remove possibilities for naked pair in column'),
  nakedPairSection('Remove possibilities for naked pair in section'),
  pointingPairTripleRow(
      'Remove possibilities for row because all values are in one section'),
  pointingPairTripleColumn(
      'Remove possibilities for column because all values are in one section'),
  rowBox(
      'Remove possibilities for section because all values are in one row'),
  columnBox(
      'Remove possibilities for section because all values are in one column'),
  hiddenPairRow('Remove possibilities from hidden pair in row'),
  hiddenPairColumn('Remove possibilities from hidden pair in column'),
  hiddenPairSection('Remove possibilities from hidden pair in section');

  const LogType(this.description);

  final String description;

  String getDescription() => description;
}
