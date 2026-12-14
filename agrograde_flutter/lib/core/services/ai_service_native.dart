import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'ai_service_base.dart';

class AiService {
  static Interpreter? _interpreter;
  static bool _isInitialised = false;

  static bool get isInitialized => _isInitialised;

  // ── Label map ──────────
  static const List<String> _labels = [
    'banana_good',
    'banana_ripe',
    'banana_rotten',
    'banana_unripe',
    'oren_good',
    'oren_ripe',
    'oren_rotten',
    'oren_unripe',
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
      debugPrint(
        '[AiService] Model not loaded or inactive. Using smart visual color analysis.',
      );
      return FruitColorAnalyzer.analyzeImageBytes(bytes);
    }

    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        return FruitColorAnalyzer.analyzeImageBytes(bytes);
      }
      final resized = img.copyResize(
        decoded,
        width: _inputSize,
        height: _inputSize,
      );
      final input = _imageToInput(resized);
      final output = List.filled(
        _labels.length,
        0.0,
      ).reshape([1, _labels.length]);

      _interpreter!.run(input, output);

      final rawLogits = (output[0] as List).cast<double>();
      final probs = _softmax(rawLogits);
      final maxIdx = probs.indexWhere(
        (v) => v == probs.reduce((a, b) => a > b ? a : b),
      );
      final label = _labels[maxIdx];
      final confidence = probs[maxIdx];

      return _parseLabel(label, confidence);
    } catch (e) {
      debugPrint(
        '[AiService] Native inference error: $e. Falling back to visual color analysis.',
      );
      return FruitColorAnalyzer.analyzeImageBytes(bytes);
    }
  }

  /// Softmax normalisation for raw logits
  static List<double> _softmax(List<double> logits) {
    if (logits.isEmpty) return [];
    final maxVal = logits.reduce((a, b) => a > b ? a : b);
    final expVals = logits.map((z) => math.exp(z - maxVal)).toList();
    final sumExp = expVals.reduce((a, b) => a + b);
    if (sumExp == 0) return List.filled(logits.length, 1.0 / logits.length);
    return expVals.map((e) => e / sumExp).toList();
  }

  /// Parse label format: "buah_status" → fruitType, ripeness, condition
  static FruitClassification _parseLabel(String label, double confidence) {
    final parts = label.split('_');
    final fruitType = parts[0]; // "banana" atau "oren"
    final status = parts
        .sublist(1)
        .join('_'); // "good", "ripe", "rotten", "unripe"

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

  static List<List<List<List<double>>>> _imageToInput(img.Image image) {
    return List.generate(
      1,
      (_) => List.generate(
        _inputSize,
        (y) => List.generate(_inputSize, (x) {
          final pixel = image.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        }),
      ),
    );
  }

  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isInitialised = false;
  }
}
