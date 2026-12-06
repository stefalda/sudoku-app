/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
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

import 'enums.dart';
import 'qqwing.dart';

/// While solving the puzzle, log steps taken in a log item. This is useful for
/// later printing out the solve history or gathering statistics about how hard
/// the puzzle was to solve.
class LogItem {
  /// The recursion level at which this item was gathered. Used for backing out
  /// log items solve branches that don't lead to a solution.
  final int round;

  /// The type of log message that will determine the message printed.
  final LogType type;

  /// Value that was set by the operation (or zero for no value)
  final int value;

  /// position on the board at which the value (if any) was set.
  final int position;

  LogItem(this.round, this.type, [this.value = 0, this.position = -1]);

  int getRound() => round;

  LogType getType() => type;

  /// Get the row (1 indexed), or -1 if no row
  int getRow() {
    if (position <= -1) return -1;
    return QQWing.cellToRow(position) + 1;
  }

  /// Get the column (1 indexed), or -1 if no column
  int getColumn() {
    if (position <= -1) return -1;
    return QQWing.cellToColumn(position) + 1;
  }

  /// Get the position (0-80) on the board or -1 if no position
  int getPosition() => position;

  /// Get the value, or -1 if no value
  int getValue() {
    if (value <= 0) return -1;
    return value;
  }

  /// The message used is determined by the type of log item.
  String getDescription() {
    final sb = StringBuffer();
    sb.write('Round: ');
    sb.write(getRound());
    sb.write(' - ');
    sb.write(getType().getDescription());
    if (value > 0 || position > -1) {
      sb.write(' (');
      if (position > -1) {
        sb.write('Row: ');
        sb.write(getRow());
        sb.write(' - Column: ');
        sb.write(getColumn());
      }
      if (value > 0) {
        if (position > -1) sb.write(' - ');
        sb.write('Value: ');
        sb.write(getValue());
      }
      sb.write(')');
    }
    return sb.toString();
  }

  @override
  String toString() => getDescription();
}
