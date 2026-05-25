import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  static final _storage = FirebaseStorage.instance;

  /// Upload an inspection image and return the download URL.
  static Future<String> uploadInspectionImage({
    required String uid,
    required String inspectionId,
    required File imageFile,
  }) async {
    final ref = _storage
        .ref()
        .child('inspections/$uid/$inspectionId.jpg');
    final task = await ref.putFile(
      imageFile,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return task.ref.getDownloadURL();
  }
}
