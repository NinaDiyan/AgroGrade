import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'ai_service_base.dart';

@JS('classifyWithTflite')
external JSPromise<JSString> _callClassifyWithTflite(JSString base64DataUrl);

@JS('eval')
external JSAny? _eval(JSString code);

class AiService {
  static bool get isInitialized => true;

  static Future<void> init() async {
    // Model loaded via WebAssembly in index.html
  }

  static Future<FruitClassification?> classifyFile(dynamic imageFile) async {
    if (imageFile == null) return null;
    final bytes = await imageFile.readAsBytes();
    return classifyBytes(bytes);
  }

  static Future<FruitClassification?> classifyBytes(Uint8List bytes) async {
    if (bytes.isEmpty) {
      return FruitColorAnalyzer.analyzeImageBytes(bytes);
    }

    // 1. Try real TFLite model via browser WebAssembly/TensorFlow.js
    if (kIsWeb) {
      try {
        final hasMethod = _eval('typeof window.classifyWithTflite === "function"'.toJS);
        if (hasMethod != null && hasMethod.dartify() == true) {
          final base64Url = 'data:image/jpeg;base64,${base64Encode(bytes)}';
          final jsPromise = _callClassifyWithTflite(base64Url.toJS);
          final jsResult = await jsPromise.toDart;
          final jsonStr = jsResult.toDart;
          final data = jsonDecode(jsonStr) as Map<String, dynamic>;

          final label = (data['label'] as String? ?? 'unknown').trim();
          final confidence = (data['confidence'] as num?)?.toDouble() ?? 0.0;
          final isFruitFlag = data['isFruit'] != false;

          debugPrint(
            '[AiService Web] Hybrid LiteRT prediction: $label ($confidence, isFruit=$isFruitFlag)',
          );

          // Reject non-fruit objects or low-confidence detections
          if (!isFruitFlag || label == 'unknown' || confidence < 0.50) {
            return FruitClassification(
              label: 'unknown',
              confidence: confidence.clamp(0.0, 0.45),
              fruitType: 'Bukan Buah',
              ripeness: 'tidak_diketahui',
              condition: 'tidak_diketahui',
            );
          }

          return _parseLabel(label, confidence);
        }
      } catch (e) {
        debugPrint('[AiService Web] TFLite Web engine error: $e. Falling back to texture/color analyzer.');
      }
    }

    // 2. Secondary fallback: Smart texture & color analyzer
    return FruitColorAnalyzer.analyzeImageBytes(bytes);
  }

  static FruitClassification _parseLabel(String label, double confidence) {
    final parts = label.split('_');
    final fruitType = parts[0]; // "banana" atau "oren"
    final status = parts.sublist(1).join('_'); // "good", "ripe", "rotten", "unripe"

    String ripeness;
    String condition;

    switch (status) {
      case 'good':
        ripeness = 'elok';
        condition = 'elok';
        break;
      case 'ripe':
        ripeness = 'matang';
        condition = 'elok';
        break;
      case 'unripe':
        ripeness = 'belum_matang';
        condition = 'elok';
        break;
      case 'rotten':
        ripeness = 'rosak';
        condition = 'rosak';
        break;
      default:
        ripeness = 'tidak_diketahui';
        condition = 'tidak_diketahui';
    }

    return FruitClassification(
      label: label,
      confidence: confidence,
      fruitType: fruitType.toLowerCase() == 'oren' ? 'Oren' : 'Pisang',
      ripeness: ripeness,
      condition: condition,
    );
  }

  static void dispose() {
    // No-op
  }
}
