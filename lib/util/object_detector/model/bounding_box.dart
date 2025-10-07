import 'dart:ui';

class BoundingBox {
  final Rect rect;
  final double confidence;
  final String label;

  BoundingBox({
    required this.rect,
    required this.confidence,
    required this.label,
  });

  Future<BoundingBox> copyWith({Rect? rect}) async {
    return BoundingBox(
      rect: rect ?? this.rect,
      confidence: confidence,
      label: label,
    );
  }
}
