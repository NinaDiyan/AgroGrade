import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:agrograde/core/services/ai_service_base.dart';

Uint8List _solidPng(int r, int g, int b, {int size = 120}) {
  final image = img.Image(width: size, height: size);
  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      image.setPixelRgb(x, y, r, g, b);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

img.Image _texturedFruitImage({
  required List<int> baseRgb,
  List<int>? spotRgb,
  double spotFraction = 0.0,
  int size = 224,
}) {
  final image = img.Image(width: size, height: size);
  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      final ripple = ((x * 7 + y * 13) % 19) - 9;
      final useSpot = spotRgb != null && ((x + y) % 100) < (spotFraction * 100);
      final rgb = useSpot ? spotRgb : baseRgb;
      image.setPixelRgb(
        x,
        y,
        (rgb[0] + ripple).clamp(0, 255),
        (rgb[1] + ripple).clamp(0, 255),
        (rgb[2] + ripple).clamp(0, 255),
      );
    }
  }
  return image;
}

void main() {
  group('AI Fruit Classification & Non-Fruit Rejection Tests', () {
    test('rejects blue, gray, and flat non-fruit images in offline analyzer', () {
      for (final bytes in [
        _solidPng(40, 90, 200), // Blue object
        _solidPng(120, 120, 125), // Gray desk / wallet
        _solidPng(230, 200, 40), // Flat artificial yellow surface
        Uint8List(0),
      ]) {
        final res = FruitColorAnalyzer.analyzeImageBytes(bytes);
        expect(res.isFruit, isFalse);
        expect(res.label, 'unknown');
        expect(res.statusLabel, 'Objek Bukan Buah');
      }
    });

    test('refineTflitePrediction rejects low-confidence output', () {
      final imgYellow = _texturedFruitImage(baseRgb: [235, 210, 40]);
      final res = FruitColorAnalyzer.refineTflitePrediction(
        [0.2, 0.2, 0.2, 0.1, 0.1, 0.1, 0.05, 0.05],
        imgYellow,
      );
      expect(res.isFruit, isFalse);
      expect(res.label, 'unknown');
    });

    test('refineTflitePrediction corrects TFLite bias on ripe yellow banana', () {
      final imgYellow = _texturedFruitImage(baseRgb: [235, 210, 40]);
      // Even when raw TFLite says banana_rotten 88%, clean yellow center ROI yields banana_ripe
      final res = FruitColorAnalyzer.refineTflitePrediction(
        [0.0, 0.0, 0.88, 0.0, 0.0, 0.0, 0.12, 0.0],
        imgYellow,
      );
      expect(res.isFruit, isTrue);
      expect(res.fruitType, 'Pisang');
      expect(res.label, 'banana_ripe');
      expect(res.statusLabel, 'Matang');
    });

    test('refineTflitePrediction corrects TFLite bias on unripe green banana and orange', () {
      final imgGreen = _texturedFruitImage(baseRgb: [65, 145, 50]);
      final bananaRes = FruitColorAnalyzer.refineTflitePrediction(
        [0.0, 0.0, 0.98, 0.01, 0.0, 0.0, 0.01, 0.0],
        imgGreen,
      );
      expect(bananaRes.fruitType, 'Pisang');
      expect(bananaRes.label, 'banana_unripe');
      expect(bananaRes.statusLabel, 'Belum Matang');

      final orangeRes = FruitColorAnalyzer.refineTflitePrediction(
        [0.0, 0.0, 0.0, 0.0, 0.93, 0.05, 0.0, 0.02],
        imgGreen,
      );
      expect(orangeRes.fruitType, 'Oren');
      expect(orangeRes.label, 'oren_unripe');
      expect(orangeRes.statusLabel, 'Belum Matang');
    });

    test('refineTflitePrediction detects rotten banana and rotten orange accurately', () {
      final imgRottenBanana = _texturedFruitImage(
        baseRgb: [200, 170, 50],
        spotRgb: [35, 25, 18],
        spotFraction: 0.40,
      );
      final bRes = FruitColorAnalyzer.refineTflitePrediction(
        [0.0, 0.0, 0.95, 0.0, 0.0, 0.0, 0.05, 0.0],
        imgRottenBanana,
      );
      expect(bRes.fruitType, 'Pisang');
      expect(bRes.label, 'banana_rotten');
      expect(bRes.statusLabel, 'Rosak');

      final imgRottenOrange = _texturedFruitImage(
        baseRgb: [230, 120, 20],
        spotRgb: [130, 145, 140],
        spotFraction: 0.30,
      );
      final oRes = FruitColorAnalyzer.refineTflitePrediction(
        [0.0, 0.0, 0.0, 0.0, 0.02, 0.09, 0.89, 0.0],
        imgRottenOrange,
      );
      expect(oRes.fruitType, 'Oren');
      expect(oRes.label, 'oren_rotten');
      expect(oRes.statusLabel, 'Rosak');
    });

    test('refineTflitePrediction classifies ripe orange as oren_ripe (never bare oren_good)', () {
      final imgOrange = _texturedFruitImage(baseRgb: [240, 130, 20]);
      final res = FruitColorAnalyzer.refineTflitePrediction(
        [0.0, 0.0, 0.0, 0.0, 0.70, 0.28, 0.01, 0.01],
        imgOrange,
      );
      expect(res.fruitType, 'Oren');
      expect(res.label, 'oren_ripe');
      expect(res.statusLabel, 'Matang');
    });
  });
}
