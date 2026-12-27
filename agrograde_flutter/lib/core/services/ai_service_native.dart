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
      final minDim = math.min(decoded.width, decoded.height);
      final cropped = img.copyCrop(
        decoded,
        x: ((decoded.width - minDim) / 2).floor(),
        y: ((decoded.height - minDim) / 2).floor(),
        width: minDim,
        height: minDim,
      );
      final resized = img.copyResize(
        cropped,
        width: _inputSize,
        height: _inputSize,
      );
      final input = _imageToInput(resized);
      final output = List.filled(
        _labels.length,
        0.0,
      ).reshape([1, _labels.length]);

      _interpreter!.run(input, output);

      final rawOutput = (output[0] as List).cast<double>();
      final sum = rawOutput.fold<double>(0.0, (a, b) => a + b);
      final looksLikeProbs =
          (sum - 1.0).abs() <= 0.05 && rawOutput.every((v) => v >= -0.01 && v <= 1.01);
      final probs = looksLikeProbs ? rawOutput : _softmax(rawOutput);
      final maxProb = probs.reduce((a, b) => a > b ? a : b);

      // Reject low-confidence detections or images lacking fruit peel characteristics
      if (maxProb < 0.55) {
        return const FruitClassification(
          label: 'unknown',
          confidence: 0.25,
          fruitType: 'Bukan Buah',
          ripeness: 'tidak_diketahui',
          condition: 'tidak_diketahui',
        );
      }

      return FruitColorAnalyzer.refineTflitePrediction(probs, cropped);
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
