import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'ai_service_base.dart';

class AiService {
  static Interpreter? _interpreter;
  static bool _isInitialised = false;

  static bool get isInitialized => _isInitialised;

  // ── Label map (Kaggle dataset labels) ─────────────────────────────────────
  static const List<String> _labels = [
    'fresh_apple',   'fresh_banana',   'fresh_bitter_gourd',
    'fresh_capsicum', 'fresh_orange',  'fresh_tomato',
    'stale_apple',   'stale_banana',   'stale_bitter_gourd',
    'stale_capsicum', 'stale_orange',  'stale_tomato',
  ];

  static const int _inputSize = 224;

  static Future<void> init() async {
    if (_isInitialised) return;
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/models/fruit_quality.tflite',
        options: InterpreterOptions()..threads = 2,
      );
      _isInitialised = true;
      debugPrint('[AiService] Native TFLite model loaded ✓');
    } catch (e) {
      debugPrint('[AiService] ⚠️ Could not load native model: $e');
    }
  }

  static Future<FruitClassification?> classifyFile(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    return classifyBytes(bytes);
  }

  static Future<FruitClassification?> classifyBytes(Uint8List bytes) async {
    if (!_isInitialised || _interpreter == null) {
      return _mockResult();
    }

    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final resized = img.copyResize(decoded, width: _inputSize, height: _inputSize);
      final input = _imageToInput(resized);
      final output = List.filled(_labels.length, 0.0).reshape([1, _labels.length]);

      _interpreter!.run(input, output);

      final probs = (output[0] as List).cast<double>();
      final maxIdx = probs.indexWhere((v) => v == probs.reduce((a, b) => a > b ? a : b));
      final label = _labels[maxIdx];
      final confidence = probs[maxIdx];

      return FruitClassification(
        label: label,
        confidence: confidence,
        isFresh: label.startsWith('fresh_'),
        fruitType: label.replaceAll('fresh_', '').replaceAll('stale_', '').replaceAll('_', ' '),
      );
    } catch (e) {
      debugPrint('[AiService] Native inference error: $e');
      return _mockResult();
    }
  }

  static List<List<List<List<double>>>> _imageToInput(img.Image image) {
    return List.generate(1, (_) =>
      List.generate(_inputSize, (y) =>
        List.generate(_inputSize, (x) {
          final pixel = image.getPixel(x, y);
          return [
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ];
        }),
      ),
    );
  }

  static FruitClassification _mockResult() => const FruitClassification(
        label: 'fresh_apple',
        confidence: 0.97,
        isFresh: true,
        fruitType: 'apple',
      );

  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isInitialised = false;
  }
}
