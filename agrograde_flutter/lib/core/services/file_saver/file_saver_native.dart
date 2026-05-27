import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class FileSaver {
  static Future<bool> saveCsv(String content, String fileName) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsString(content);
      
      debugPrint('[FileSaverNative] Success: Created temp CSV file at: ${file.path}');
      
      final result = await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv')],
        subject: fileName,
      );
      
      debugPrint('[FileSaverNative] Success: Opened share sheet for "$fileName" with status: ${result.status}');
      return true;
    } catch (e) {
      debugPrint('[FileSaverNative] Error: Failed to save or share CSV file: $e');
      return false;
    }
  }

  static Future<bool> saveBytes(List<int> bytes, String fileName, String mimeType) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);
      
      debugPrint('[FileSaverNative] Success: Created temp binary file at: ${file.path}');
      
      final result = await Share.shareXFiles(
        [XFile(file.path, mimeType: mimeType)],
        subject: fileName,
      );
      
      debugPrint('[FileSaverNative] Success: Opened share sheet for "$fileName" with status: ${result.status}');
      return true;
    } catch (e) {
      debugPrint('[FileSaverNative] Error: Failed to save or share binary file: $e');
      return false;
    }
  }

  static Future<bool> previewPdf(List<int> bytes) async {
    return saveBytes(bytes, 'agrograde_preview.pdf', 'application/pdf');
  }
}
