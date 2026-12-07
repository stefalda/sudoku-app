import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sudoku_app/ocr.dart';

/// Run on a device after pushing photos to /sdcard/Pictures/sudoku:
///   `flutter test integration_test/ocr_test.dart -d <device>`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reads the example photos', (tester) async {
    final dir = Directory(
      '/storage/emulated/0/Android/data/com.sfalda.sudoku/files/examples',
    );
    if (!dir.existsSync()) {
      // Push photos there before running, e.g.:
      //   adb push examples/*.jpg \
      //     /sdcard/Android/data/com.sfalda.sudoku/files/examples/
      return;
    }
    final names = [
      for (final file in dir.listSync().whereType<File>())
        if (file.path.toLowerCase().endsWith('.jpg'))
          file.uri.pathSegments.last,
    ];
    final recogniser = TextRecognizer(script: TextRecognitionScript.latin);
    for (final name in names) {
      final file = File('${dir.path}/$name');
      final result = await recogniser.processImage(
        InputImage.fromFilePath(file.path),
      );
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
      final digits = tokens
          .where(
            (t) =>
                t.text.trim().length == 1 &&
                int.tryParse(t.text.trim()) != null &&
                int.parse(t.text.trim()) > 0,
          )
          .toList();
      final grid = gridFromTokens(tokens);
      final xs = digits.map((t) => t.center.dx).toList()..sort();
      final ys = digits.map((t) => t.center.dy).toList()..sort();
      // ignore: avoid_print
      print(
        'PHOTO $name: blocks=${result.blocks.length} tokens=${tokens.length} '
        'digits=${digits.length} '
        'x=[${xs.isEmpty ? '-' : xs.first.toStringAsFixed(0)}..'
        '${xs.isEmpty ? '-' : xs.last.toStringAsFixed(0)}] '
        'y=[${ys.isEmpty ? '-' : ys.first.toStringAsFixed(0)}..'
        '${ys.isEmpty ? '-' : ys.last.toStringAsFixed(0)}] '
        'grid=${grid == null ? 'null' : grid.where((v) => v > 0).length}',
      );
      if (grid != null) {
        // ignore: avoid_print
        print(
          '  rows: ${[for (int r = 0; r < 9; r++) grid.sublist(r * 9, r * 9 + 9).map((v) => v == 0 ? '.' : '$v').join()]}',
        );
      }
    }
    await recogniser.close();
  });
}
