import 'dart:io';
import 'dart:typed_data';
import 'ai_service_base.dart';

class AiService {
  static bool get isInitialized => true;

  static Future<void> init() async {
    // No-op on Web / Platforms without FFI support.
  }

  static Future<FruitClassification?> classifyFile(File imageFile) async {
    return _mockResult();
  }

  static Future<FruitClassification?> classifyBytes(Uint8List bytes) async {
    return _mockResult();
  }

  static FruitClassification _mockResult() => const FruitClassification(
        label: 'fresh_apple',
        confidence: 0.97,
        isFresh: true,
        fruitType: 'apple',
      );

  static void dispose() {
    // No-op on Web / Platforms without FFI support.
  }
}
