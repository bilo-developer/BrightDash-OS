import 'dart:io';
import 'package:flutter/foundation.dart';

/// BrightDash OS — OCR Service
///
/// Uses native Linux tools (grim, slurp, tesseract) to capture a screen
/// region, extract text from it, and copy the result to clipboard.
class OcrService {
  static const String _tempDir = '/data/brightdash/ocr-temp';

  /// Performs OCR on a user-selected screen region.
  ///
  /// Workflow:
  /// 1. `slurp` — lets user draw a rectangle on screen
  /// 2. `grim` — captures that region as PNG
  /// 3. `tesseract` — extracts text from the PNG
  /// 4. `wl-copy` — copies the result to Wayland clipboard
  ///
  /// Returns the extracted text, or null if cancelled/failed.
  static Future<String?> captureAndRecognize({String lang = 'tur+eng'}) async {
    if (!Platform.isLinux) {
      debugPrint('OCR: Only supported on Linux');
      return null;
    }

    try {
      // Ensure temp directory exists
      await Directory(_tempDir).create(recursive: true);

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final imagePath = '$_tempDir/ocr_$timestamp.png';
      final textPath = '$_tempDir/ocr_$timestamp';

      // Step 1: Let user select a region with slurp
      final slurpResult = await Process.run('slurp', []);
      if (slurpResult.exitCode != 0) {
        debugPrint('OCR: User cancelled selection');
        return null; // User cancelled
      }
      final region = slurpResult.stdout.toString().trim();
      if (region.isEmpty) return null;

      // Step 2: Capture the selected region with grim
      final grimResult = await Process.run('grim', ['-g', region, imagePath]);
      if (grimResult.exitCode != 0) {
        debugPrint('OCR: grim capture failed: ${grimResult.stderr}');
        return null;
      }

      // Step 3: Run Tesseract OCR
      final tessResult = await Process.run(
        'tesseract',
        [imagePath, textPath, '-l', lang],
      );
      if (tessResult.exitCode != 0) {
        debugPrint('OCR: tesseract failed: ${tessResult.stderr}');
        return null;
      }

      // Step 4: Read the extracted text
      final textFile = File('$textPath.txt');
      if (!await textFile.exists()) {
        debugPrint('OCR: output text file not found');
        return null;
      }
      final extractedText = await textFile.readAsString();
      final trimmedText = extractedText.trim();

      if (trimmedText.isEmpty) {
        debugPrint('OCR: no text detected in selection');
        return null;
      }

      // Step 5: Copy to Wayland clipboard
      final copyProcess = await Process.start('wl-copy', []);
      copyProcess.stdin.writeln(trimmedText);
      await copyProcess.stdin.close();
      await copyProcess.exitCode;

      // Cleanup temp files
      try {
        await File(imagePath).delete();
        await textFile.delete();
      } catch (_) {}

      debugPrint('OCR: extracted ${trimmedText.length} chars');
      return trimmedText;
    } catch (e) {
      debugPrint('OCR: Error: $e');
      return null;
    }
  }

  /// Check if OCR tools are available on this system.
  static Future<bool> isAvailable() async {
    if (!Platform.isLinux) return false;
    try {
      final results = await Future.wait([
        Process.run('which', ['tesseract']),
        Process.run('which', ['grim']),
        Process.run('which', ['slurp']),
        Process.run('which', ['wl-copy']),
      ]);
      return results.every((r) => r.exitCode == 0);
    } catch (_) {
      return false;
    }
  }
}
