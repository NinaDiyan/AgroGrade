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

/// Center-ROI peel metrics used to refine TFLite predictions and reject non-fruit objects.
class FruitPeelAnalysis {
  final int yellow;
  final int orange;
  final int green;
  final int darkRot;
  final int brownRot;
  final int moldGray;
  final int nonFruit;
  final int totalSampled;
  final int totalNonWhite;

  const FruitPeelAnalysis({
    required this.yellow,
    required this.orange,
    required this.green,
    required this.darkRot,
    required this.brownRot,
    required this.moldGray,
    required this.nonFruit,
    required this.totalSampled,
    required this.totalNonWhite,
  });

  int get healthyFruitColorPixels => yellow + orange + green;
}

/// Penganalisis visual warna & tekstur kualiti buah pintar (Smart Color, Texture & Rot Analyzer).
/// Digunakan sebagai pengesahan kematangan/kerosakan bersama model TFLite serta fallback offline.
class FruitColorAnalyzer {
  static FruitPeelAnalysis analyzeCenterPeel(img.Image image) {
    // Inner ROI: 24%..76% of center square crop (focuses on fruit inside camera brackets)
    final minDim = math.min(image.width, image.height);
    final cropX = ((image.width - minDim) / 2).floor();
    final cropY = ((image.height - minDim) / 2).floor();
    final startX = cropX + (minDim * 0.24).round();
    final endX = cropX + (minDim * 0.76).round();
    final startY = cropY + (minDim * 0.24).round();
    final endY = cropY + (minDim * 0.76).round();

    final spanX = math.max(1, endX - startX);
    final spanY = math.max(1, endY - startY);
    final stepX = (spanX / 58).clamp(1, 100).round();
    final stepY = (spanY / 58).clamp(1, 100).round();

    int yellow = 0;
    int orange = 0;
    int green = 0;
    int darkRot = 0;
    int brownRot = 0;
    int moldGray = 0;
    int nonFruit = 0;
    int totalSampled = 0;
    int totalNonWhite = 0;

    for (int y = startY; y < endY; y += stepY) {
      for (int x = startX; x < endX; x += stepX) {
        final p = image.getPixel(x, y);
        final r = p.r / 255.0;
        final g = p.g / 255.0;
        final b = p.b / 255.0;

        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final d = maxC - minC;

        double h = 0;
        if (d > 1e-4) {
          if (maxC == r) {
            h = ((g - b) / d) % 6;
          } else if (maxC == g) {
            h = (b - r) / d + 2;
          } else {
            h = (r - g) / d + 4;
          }
          h *= 60;
          if (h < 0) h += 360;
        }
        final s = maxC > 1e-4 ? d / maxC : 0.0;
        final v = maxC;

        totalSampled++;
        if (s < 0.14 && v > 0.72) continue; // Ignore neutral white/paper background
        totalNonWhite++;

        if (h >= 38 && h <= 66 && s >= 0.30 && v >= 0.42) {
          yellow++;
        } else if (h >= 6 && h < 38 && s >= 0.48 && v >= 0.45) {
          orange++;
        } else if (h > 66 && h <= 160 && s >= 0.20 && v >= 0.20) {
          green++;
        } else if (v < 0.18) {
          darkRot++;
        } else if (h >= 8 && h <= 42 && s >= 0.28 && v >= 0.18 && v < 0.36) {
          brownRot++;
        } else if (h >= 70 && h <= 215 && s >= 0.04 && s < 0.25 && v >= 0.30 && v <= 0.72) {
          moldGray++;
        } else {
          nonFruit++;
        }
      }
    }

    return FruitPeelAnalysis(
      yellow: yellow,
      orange: orange,
      green: green,
      darkRot: darkRot,
      brownRot: brownRot,
      moldGray: moldGray,
      nonFruit: nonFruit,
      totalSampled: totalSampled,
      totalNonWhite: totalNonWhite,
    );
  }

  /// Combines AgroGrade 8-class TFLite softmax probabilities with center-ROI peel checks
  /// to correct dataset bias (e.g., wooden backgrounds) and reject non-fruit objects.
  static FruitClassification refineTflitePrediction(
    List<double> probs,
    img.Image image,
  ) {
    if (probs.length < 8) return _fallbackUnknown();

    final maxProb = probs.reduce((a, b) => a > b ? a : b);
    if (maxProb < 0.50) return _fallbackUnknown();

    final peel = analyzeCenterPeel(image);
    if (peel.totalNonWhite < 40 || peel.healthyFruitColorPixels < 30) {
      return _fallbackUnknown();
    }

    final bananaProb = probs[0] + probs[1] + probs[2] + probs[3];
    final orenProb = probs[4] + probs[5] + probs[6] + probs[7];
    final isBanana = bananaProb >= orenProb;

    String label;
    double conf;

    if (isBanana) {
      // On bananas, orange-brown pixels belong to dark rot/browning spots rather than healthy peel
      final rotPixels = peel.darkRot + peel.brownRot + peel.orange;
      final bananaMass = math.max(1, peel.yellow + peel.green + rotPixels);
      final yellowShare = peel.yellow / bananaMass;
      final greenShare = peel.green / bananaMass;
      final rotShare = rotPixels / bananaMass;

      if (probs[3] >= 0.55 || (greenShare >= 0.42 && greenShare > yellowShare)) {
        label = 'banana_unripe';
        conf = (probs[3] >= 0.55 ? probs[3] : 0.85 + greenShare * 0.11).clamp(0.84, 0.97);
      } else if (probs[2] >= 0.50 && rotShare >= 0.22) {
        label = 'banana_rotten';
        conf = probs[2].clamp(0.85, 0.98);
      } else if (yellowShare >= 0.45 && rotShare < 0.25) {
        label = 'banana_ripe';
        conf = (0.84 + yellowShare * 0.12).clamp(0.84, 0.97);
      } else if (greenShare >= 0.35) {
        label = 'banana_unripe';
        conf = 0.85;
      } else if (rotShare >= 0.28) {
        label = 'banana_rotten';
        conf = 0.86;
      } else {
        label = 'banana_ripe';
        conf = 0.86;
      }
    } else {
      final citrusMass = math.max(1, peel.orange + peel.green + peel.yellow);
      final greenShare = peel.green / citrusMass;

      if (probs[6] >= 0.45) {
        label = 'oren_rotten';
        conf = probs[6].clamp(0.85, 0.98);
      } else if (probs[7] >= 0.45 || (greenShare >= 0.45 && peel.green > peel.orange * 1.1)) {
        label = 'oren_unripe';
        conf = (probs[7] >= 0.45 ? probs[7] : 0.85 + greenShare * 0.10).clamp(0.85, 0.96);
      } else {
        label = 'oren_ripe';
        conf = math.max(probs[5], probs[4] + probs[5] * 0.5).clamp(0.85, 0.97);
      }
    }

    return _fromLabel(label, conf);
  }

  static FruitClassification analyzeImageBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return _fallbackUnknown();
    }

    try {
      final image = img.decodeImage(bytes);
      if (image == null) {
        return _fallbackUnknown();
      }

      final peel = analyzeCenterPeel(image);
      if (peel.totalSampled == 0 || peel.totalNonWhite < 40) {
        return _fallbackUnknown();
      }

      final validFruitPixels = peel.healthyFruitColorPixels;
      final fruitCoverage = validFruitPixels / math.max(1, peel.totalNonWhite);
      // Reject non-fruit objects (blue/purple/gray/skin-tone/flat objects)
      if (validFruitPixels < 40 || fruitCoverage < 0.22) {
        return _fallbackUnknown();
      }

      // Check brightness/saturation variance across center ROI to reject flat artificial surfaces
      final minDim = math.min(image.width, image.height);
      final cropX = ((image.width - minDim) / 2).floor();
      final cropY = ((image.height - minDim) / 2).floor();
      final startX = cropX + (minDim * 0.24).round();
      final endX = cropX + (minDim * 0.76).round();
      final startY = cropY + (minDim * 0.24).round();
      final endY = cropY + (minDim * 0.76).round();
      final stepX = (math.max(1, endX - startX) / 24).clamp(1, 100).round();
      final stepY = (math.max(1, endY - startY) / 24).clamp(1, 100).round();

      final vals = <double>[];
      final sats = <double>[];
      for (int y = startY; y < endY; y += stepY) {
        for (int x = startX; x < endX; x += stepX) {
          final p = image.getPixel(x, y);
          final r = p.r / 255.0;
          final g = p.g / 255.0;
          final b = p.b / 255.0;
          final maxC = math.max(r, math.max(g, b));
          final minC = math.min(r, math.min(g, b));
          final s = maxC > 1e-4 ? (maxC - minC) / maxC : 0.0;
          if (s < 0.14 && maxC > 0.72) continue;
          vals.add(maxC);
          sats.add(s);
        }
      }
      if (vals.length >= 30) {
        final meanV = vals.reduce((a, b) => a + b) / vals.length;
        final stdV = math.sqrt(
          vals.map((v) => math.pow(v - meanV, 2)).reduce((a, b) => a + b) / vals.length,
        );
        final meanS = sats.reduce((a, b) => a + b) / sats.length;
        final stdS = math.sqrt(
          sats.map((s) => math.pow(s - meanS, 2)).reduce((a, b) => a + b) / sats.length,
        );
        if (stdV < 0.015 && stdS < 0.015) {
          return _fallbackUnknown();
        }
      }

      final isOrange = peel.orange > peel.yellow * 1.15 && peel.orange > peel.green * 0.45;
      final rotTotal = peel.darkRot + peel.brownRot + (isOrange ? peel.moldGray : peel.orange);
      final mass = math.max(1, peel.yellow + peel.green + (isOrange ? peel.orange : 0) + rotTotal);
      final rotRatio = rotTotal / mass;
      final greenRatio = peel.green / mass;

      String label;
      double conf;
      if (rotRatio >= 0.25) {
        label = isOrange ? 'oren_rotten' : 'banana_rotten';
        conf = (0.82 + 0.12 * rotRatio).clamp(0.80, 0.94);
      } else if (greenRatio >= 0.38) {
        label = isOrange ? 'oren_unripe' : 'banana_unripe';
        conf = (0.82 + 0.12 * greenRatio).clamp(0.80, 0.94);
      } else {
        label = isOrange ? 'oren_ripe' : 'banana_ripe';
        conf = (0.82 + 0.10 * fruitCoverage).clamp(0.80, 0.94);
      }

      return _fromLabel(label, conf);
    } catch (_) {
      return _fallbackUnknown();
    }
  }

  static FruitClassification _fromLabel(String label, double confidence) {
    final parts = label.split('_');
    final fruitType = parts[0].toLowerCase() == 'oren' ? 'Oren' : 'Pisang';
    final status = parts.sublist(1).join('_');

    switch (status) {
      case 'good':
        return FruitClassification(
          label: label,
          confidence: confidence,
          fruitType: fruitType,
          ripeness: 'elok',
          condition: 'elok',
        );
      case 'ripe':
        return FruitClassification(
          label: label,
          confidence: confidence,
          fruitType: fruitType,
          ripeness: 'matang',
          condition: 'elok',
        );
      case 'unripe':
        return FruitClassification(
          label: label,
          confidence: confidence,
          fruitType: fruitType,
          ripeness: 'belum_matang',
          condition: 'elok',
        );
      case 'rotten':
        return FruitClassification(
          label: label,
          confidence: confidence,
          fruitType: fruitType,
          ripeness: 'rosak',
          condition: 'rosak',
        );
      default:
        return _fallbackUnknown();
    }
  }

  static FruitClassification _fallbackUnknown() => const FruitClassification(
        label: 'unknown',
        confidence: 0.25,
        fruitType: 'Bukan Buah',
        ripeness: 'tidak_diketahui',
        condition: 'tidak_diketahui',
      );
}
