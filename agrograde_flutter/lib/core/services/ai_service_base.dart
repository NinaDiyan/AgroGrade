import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;

class FruitClassification {
  final String label;      // e.g. "banana_good", "banana_ripe", "banana_rotten", "banana_unripe", "oren_good", "oren_ripe", "oren_rotten", "oren_unripe", "unknown"
  final double confidence; // 0.0 – 1.0
  final String fruitType;  // "Pisang", "Oren", atau "Bukan Buah"
  final String ripeness;   // "elok", "matang", "belum_matang", "rosak", "tidak_diketahui"
  final String condition;  // "elok", "rosak", "tidak_diketahui"

  const FruitClassification({
    required this.label,
    required this.confidence,
    required this.fruitType,
    required this.ripeness,
    required this.condition,
  });

  /// Adakah ini buah yang sah (Pisang atau Oren)
  bool get isFruit => fruitType == 'Pisang' || fruitType == 'Oren';

  /// Adakah buah ni elok (bukan rosak)
  bool get isGood => isFruit && statusLabel != 'Rosak';

  /// Adakah buah ni matang atau elok sedia pasaran
  bool get isRipe => isFruit && (statusLabel == 'Matang' || statusLabel == 'Elok');

  /// 4 Status Rasmi berdasarkan trained model:
  /// 1. Elok (dari _good: banana_good, oren_good)
  /// 2. Matang (dari _ripe: banana_ripe, oren_ripe)
  /// 3. Belum Matang (dari _unripe: banana_unripe, oren_unripe)
  /// 4. Rosak (dari _rotten: banana_rotten, oren_rotten)
  String get statusLabel {
    if (!isFruit) return 'Objek Bukan Buah';
    final l = label.toLowerCase();
    if (l.contains('rotten') || condition == 'rosak') return 'Rosak';
    if (l.contains('unripe') || ripeness == 'belum_matang' || ripeness == 'belum matang') return 'Belum Matang';
    if (l.contains('good') || ripeness == 'elok') return 'Elok';
    if (l.contains('ripe') || ripeness == 'matang') return 'Matang';
    return 'Elok';
  }

  /// Grade berdasarkan 4 status kualiti AgroGrade:
  /// - Elok → Grade A (Kualiti Terbaik / Eksport)
  /// - Matang → Grade B (Sedia Pasaran / Segar)
  /// - Belum Matang → Grade C (Perlu Pemeraman)
  /// - Rosak → Grade D (Ditolak / Defective)
  String get grade {
    if (!isFruit) return 'N/A';
    switch (statusLabel) {
      case 'Elok':
        return 'A';
      case 'Matang':
        return 'B';
      case 'Belum Matang':
        return 'C';
      case 'Rosak':
        return 'D';
      default:
        return 'B';
    }
  }

  @override
  String toString() =>
      'FruitClassification(label: $label, status: $statusLabel, confidence: ${(confidence * 100).toStringAsFixed(1)}%, grade: $grade)';
}

/// Penganalisis visual warna & tekstur kualiti buah pintar (Smart Color, Texture & Rot Analyzer).
/// Digunakan pada Flutter Web atau sebagai fallback apabila model native TFLite tidak aktif.
class FruitColorAnalyzer {
  static FruitClassification analyzeImageBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return _fallbackUnknown();
    }

    try {
      final image = img.decodeImage(bytes);
      if (image == null) {
        return _fallbackUnknown();
      }

      // Sample piksel di kawasan tengah (pusat fokus kamera: 15% - 85%)
      final startX = (image.width * 0.15).round();
      final endX = (image.width * 0.85).round();
      final startY = (image.height * 0.15).round();
      final endY = (image.height * 0.85).round();

      final widthSpan = math.max(1, endX - startX);
      final heightSpan = math.max(1, endY - startY);
      final stepX = (widthSpan / 35).clamp(1, 100).round();
      final stepY = (heightSpan / 35).clamp(1, 100).round();

      int orangeCount = 0;
      int yellowCount = 0;
      int greenCount = 0;
      int darkRotCount = 0;
      int brownNecrosisCount = 0;
      int fruitPixels = 0;

      final List<double> valSamples = [];
      final List<double> satSamples = [];

      for (int y = startY; y < endY; y += stepY) {
        for (int x = startX; x < endX; x += stepX) {
          final p = image.getPixel(x, y);
          final r = p.r / 255.0;
          final g = p.g / 255.0;
          final b = p.b / 255.0;

          final maxC = math.max(r, math.max(g, b));
          final minC = math.min(r, math.min(g, b));
          final delta = maxC - minC;

          double hue = 0;
          if (delta > 0.0001) {
            if (maxC == r) {
              hue = (60 * ((g - b) / delta)) % 360;
              if (hue < 0) hue += 360;
            } else if (maxC == g) {
              hue = 60 * (((b - r) / delta) + 2);
            } else {
              hue = 60 * (((r - g) / delta) + 4);
            }
          }

          final sat = maxC > 0.0001 ? delta / maxC : 0.0;
          final val = maxC;

          // Abaikan latar belakang yang neutral/putih/kelabu cair
          if (sat < 0.12 && val > 0.72) continue;

          fruitPixels++;
          valSamples.add(val);
          satSamples.add(sat);

          // Kesan tompok reput hitam atau lebam perang (Rot / Necrosis)
          if (val < 0.22) {
            // Hitam / lebam gelap
            darkRotCount++;
          } else if (sat >= 0.20 && val <= 0.45 && hue >= 15 && hue <= 45) {
            // Perang kehitaman (browning/necrosis pada kulit pisang/oren rosak)
            brownNecrosisCount++;
          } else if (hue >= 10 && hue <= 42 && sat >= 0.22) {
            // Spektrum warna oren
            orangeCount++;
          } else if (hue > 42 && hue <= 75 && sat >= 0.22) {
            // Spektrum warna kuning pisang
            yellowCount++;
          } else if (hue > 75 && hue <= 150 && sat >= 0.18) {
            // Spektrum warna hijau (Belum matang)
            greenCount++;
          }
        }
      }

      if (fruitPixels < 20) {
        return _fallbackUnknown();
      }

      // Check standard deviation untuk kesan objek buatan manusia (cth cawan kuning plastik tanpa tekstur organik)
      if (valSamples.length >= 30) {
        final meanVal = valSamples.reduce((a, b) => a + b) / valSamples.length;
        final varianceVal = valSamples.map((v) => math.pow(v - meanVal, 2)).reduce((a, b) => a + b) / valSamples.length;
        final stdDevVal = math.sqrt(varianceVal);

        final meanSat = satSamples.reduce((a, b) => a + b) / satSamples.length;
        final varianceSat = satSamples.map((s) => math.pow(s - meanSat, 2)).reduce((a, b) => a + b) / satSamples.length;
        final stdDevSat = math.sqrt(varianceSat);

        // Permukaan buatan manusia (cawan plastik / seramik / kertas warna rata) mempunyai variasi tekstur sifar/sangat rendah
        if (stdDevVal < 0.005 && stdDevSat < 0.005 && darkRotCount == 0 && brownNecrosisCount == 0 && greenCount == 0) {
          return const FruitClassification(
            label: 'unknown',
            confidence: 0.35,
            fruitType: 'Bukan Buah',
            ripeness: 'tidak_diketahui',
            condition: 'tidak_diketahui',
          );
        }
      }

      // Tentukan jenis buah
      final isOrange = orangeCount > yellowCount;
      final totalRotCount = darkRotCount + brownNecrosisCount;
      final rotRatio = totalRotCount / fruitPixels;
      final greenRatio = greenCount / fruitPixels;

      final fruitType = isOrange ? 'Oren' : 'Pisang';
      String ripeness;
      String condition;
      String label;
      double confidence;

      // Ambang kerosakan buah (Rot / Necrosis)
      if (rotRatio >= 0.16) {
        condition = 'rosak';
        ripeness = 'rosak';
        label = isOrange ? 'oren_rotten' : 'banana_rotten';
        confidence = (0.86 + 0.10 * rotRatio.clamp(0.0, 1.0)).clamp(0.82, 0.96);
      } else if (greenRatio >= 0.18) {
        condition = 'elok';
        ripeness = 'belum_matang';
        label = isOrange ? 'oren_unripe' : 'banana_unripe';
        confidence = (0.86 + 0.10 * greenRatio.clamp(0.0, 1.0)).clamp(0.82, 0.96);
      } else {
        final totalColor = orangeCount + yellowCount + 1;
        final dominantRatio = isOrange ? orangeCount / totalColor : yellowCount / totalColor;

        if (dominantRatio >= 0.72 && rotRatio < 0.05) {
          // Warna sangat sekata, kulit elok segar (Grade A - Elok)
          condition = 'elok';
          ripeness = 'elok';
          label = isOrange ? 'oren_good' : 'banana_good';
          confidence = (0.88 + 0.09 * dominantRatio).clamp(0.85, 0.98);
        } else {
          // Matang standard (Grade B - Matang)
          condition = 'elok';
          ripeness = 'matang';
          label = isOrange ? 'oren_ripe' : 'banana_ripe';
          confidence = (0.85 + 0.10 * dominantRatio).clamp(0.82, 0.95);
        }
      }

      return FruitClassification(
        label: label,
        confidence: confidence,
        fruitType: fruitType,
        ripeness: ripeness,
        condition: condition,
      );
    } catch (_) {
      return _fallbackUnknown();
    }
  }

  static FruitClassification _fallbackUnknown() => const FruitClassification(
        label: 'unknown',
        confidence: 0.30,
        fruitType: 'Bukan Buah',
        ripeness: 'tidak_diketahui',
        condition: 'tidak_diketahui',
      );
}
