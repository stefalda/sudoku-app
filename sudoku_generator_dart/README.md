# QQWing for Dart

Dart port of [QQWing](http://qqwing.com/) 1.3.4, the Sudoku solver and
generator by Stephen Ostermiller. The port follows the Java implementation
(`qqwing-1.3.4/src/java/com/qqwing/`) line by line, so it produces the same
solve steps, statistics and difficulty ratings.

## Library

```dart
import 'package:qqwing/qqwing.dart';

final qq = QQWing();
qq.generatePuzzleSymmetry(Symmetry.rotate90);
qq.solve();
print(qq.getPuzzleString());
print('Difficulty: ${qq.getDifficultyAsString()}');
```

## Command line

```
dart run bin/qqwing.dart --generate 5 --difficulty expert
dart run bin/qqwing.dart --solve --one-line < puzzles.txt
```

All options of the original CLI are supported. `--threads` is accepted and
ignored (single isolate).

## Tests

```
dart test
```

`test/app_test.dart` reproduces the upstream shell test suite
(`qqwing-1.3.4/test/app/`) against the Dart CLI, including the exact
`--log-history --csv --stats` output.

## Differences from the Java original

Two Java-only bugs are not reproduced (C++/JS already behave correctly):

- `--difficulty any` is accepted as `Unknown`, as the help text promises. Java
  rejects it because `Difficulty.get` calls `valueOf("ANY")`.
- `--symmetry random` always picks one of `rotate90`, `rotate180`, `mirror`,
  `flip`. Java's `getRandomSymmetry` could return `RANDOM`, which then fell
  through to "no symmetry" and produced an asymmetric puzzle.

## License

GPL-2.0-or-later, same as QQWing. See `LICENSE`.

Copyright (C) 2006-2014 Stephen Ostermiller, Jacques Bensimon, Joel Yarde.
