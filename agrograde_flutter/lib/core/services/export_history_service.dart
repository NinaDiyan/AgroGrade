import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'firestore_service.dart';

class ExportHistoryService {
  /// Stay comfortably under Firestore's 1 MiB document limit.
  static const int maxInlineBase64Chars = 700 * 1024;

  static final List<Map<String, dynamic>> _memoryExports = [];
  static final StreamController<List<Map<String, dynamic>>> _memoryController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  static DateTime? parseTimestamp(Map<String, dynamic> item) {
    final ts = item['timestamp'];
    if (ts is Timestamp) return ts.toDate();
    if (ts is DateTime) return ts;
    final createdAtMs = item['createdAtMs'];
    if (createdAtMs is int) {
      return DateTime.fromMillisecondsSinceEpoch(createdAtMs);
    }
    return null;
  }

  static List<Map<String, dynamic>> _sortedCopy(
    List<Map<String, dynamic>> entries,
  ) {
    final copy = List<Map<String, dynamic>>.from(entries);
    copy.sort((a, b) {
      final da = parseTimestamp(a) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = parseTimestamp(b) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });
    return copy;
  }

  static Stream<List<Map<String, dynamic>>> watchExports() {
    if (!FirestoreService.isFirebaseAvailable) {
      return Stream<List<Map<String, dynamic>>>.multi((controller) {
        controller.add(_sortedCopy(_memoryExports));
        final sub = _memoryController.stream.listen(
          controller.add,
          onError: controller.addError,
        );
        controller.onCancel = sub.cancel;
      });
    }

    return FirebaseFirestore.instance
        .collection('exports')
        .snapshots()
        .map((snapshot) {
      final docs = snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = (data['id'] as String?)?.isNotEmpty == true
            ? data['id']
            : doc.id;
        return data;
      }).toList();
      return _sortedCopy(docs);
    });
  }

  static Future<String> recordExport({
    required String fileName,
    required String format,
    required int recordsCount,
    required List<int> bytes,
    required String exportedBy,
    required String source,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final exportId = 'exp_$nowMs';
    final encoded = base64Encode(bytes);
    final isTruncated = encoded.length > maxInlineBase64Chars;

    final record = <String, dynamic>{
      'id': exportId,
      'fileName': fileName,
      'format': format.toLowerCase(),
      'recordsCount': recordsCount,
      'exportedBy': exportedBy.trim(),
      'source': source,
      'createdAtMs': nowMs,
      'fileData': isTruncated ? '' : encoded,
      'fileTruncated': isTruncated,
    };

    if (!FirestoreService.isFirebaseAvailable) {
      _memoryExports.insert(0, {
        ...record,
        'timestamp': DateTime.fromMillisecondsSinceEpoch(nowMs),
      });
      _memoryController.add(_sortedCopy(_memoryExports));
      return exportId;
    }

    await FirebaseFirestore.instance
        .collection('exports')
        .doc(exportId)
        .set({
      ...record,
      'timestamp': FieldValue.serverTimestamp(),
    });
    debugPrint(
      '[ExportHistoryService] Saved real-time export exports/$exportId (source=$source, truncated=$isTruncated)',
    );
    return exportId;
  }

  static Future<void> deleteExport(String id) async {
    if (id.isEmpty) return;

    if (!FirestoreService.isFirebaseAvailable) {
      _memoryExports.removeWhere((item) => item['id'] == id);
      _memoryController.add(_sortedCopy(_memoryExports));
      return;
    }

    await FirebaseFirestore.instance.collection('exports').doc(id).delete();
  }

  @visibleForTesting
  static void clearMemoryForTesting() {
    _memoryExports.clear();
    _memoryController.add(const []);
  }
}
