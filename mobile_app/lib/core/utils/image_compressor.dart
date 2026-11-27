import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class ImageCompressor {
  static Future<File> compressProofImage(File sourceFile) async {
    final qualities = <int>[85, 70, 55, 40, 25];
    Uint8List? resultBytes;

    for (final quality in qualities) {
      try {
        resultBytes = await FlutterImageCompress.compressWithFile(
          sourceFile.absolute.path,
          minWidth: 1280,
          minHeight: 1280,
          quality: quality,
          format: CompressFormat.jpeg,
        );

        if (resultBytes != null && resultBytes.length <= 200 * 1024) {
          break;
        }
      } catch (_) {
        // Continue trying lower qualities or fail if none work
      }
    }

    if (resultBytes == null || resultBytes.length > 200 * 1024) {
      throw Exception('Could not compress image under 200 KB');
    }

    final tempDir = Directory.systemTemp;
    final targetPath = '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}_compressed.jpg';
    final compressedFile = File(targetPath);
    await compressedFile.writeAsBytes(resultBytes);
    return compressedFile;
  }
}
