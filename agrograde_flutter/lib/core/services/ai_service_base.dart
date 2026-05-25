class FruitClassification {
  final String label;     // e.g. "fresh_apple"
  final double confidence; // 0.0 – 1.0
  final bool isFresh;
  final String fruitType; // e.g. "apple"

  const FruitClassification({
    required this.label,
    required this.confidence,
    required this.isFresh,
    required this.fruitType,
  });

  /// Human-readable status for display.
  String get statusLabel => isFresh ? 'Good' : 'Defective';

  /// Grade derived from confidence.
  String get grade {
    if (!isFresh) return 'Defective';
    if (confidence >= 0.95) return 'A+';
    if (confidence >= 0.85) return 'A';
    if (confidence >= 0.70) return 'B';
    return 'C';
  }

  @override
  String toString() =>
      'FruitClassification(label: $label, confidence: ${(confidence * 100).toStringAsFixed(1)}%, grade: $grade)';
}
