// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/foundation.dart';

class FileSaver {
  static Future<bool> saveCsv(String content, String fileName) async {
    try {
      final bytes = utf8.encode(content);
      final blob = html.Blob([bytes], 'text/csv');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = fileName;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);
      debugPrint('[FileSaverWeb] Success: Triggered browser CSV download for file "$fileName".');
      return true;
    } catch (e) {
      debugPrint('[FileSaverWeb] Error: Failed to trigger CSV download: $e');
      return false;
    }
  }

  static Future<bool> saveBytes(List<int> bytes, String fileName, String mimeType) async {
    try {
      final blob = html.Blob([bytes], mimeType);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = fileName;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);
      debugPrint('[FileSaverWeb] Success: Triggered browser binary download for file "$fileName".');
      return true;
    } catch (e) {
      debugPrint('[FileSaverWeb] Error: Failed to trigger binary download: $e');
      return false;
    }
  }

  static Future<bool> previewPdf(List<int> bytes) async {
    try {
      final blob = html.Blob([bytes], 'application/pdf');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.window.open(url, '_blank');
      debugPrint('[FileSaverWeb] Success: Opened PDF preview in new tab.');
      return true;
    } catch (e) {
      debugPrint('[FileSaverWeb] Error: Failed to open PDF preview: $e');
      return false;
    }
  }
}
