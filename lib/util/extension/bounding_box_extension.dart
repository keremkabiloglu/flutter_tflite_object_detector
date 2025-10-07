import 'dart:ui';

import '../object_detector/model/bounding_box.dart';

extension BoundingBoxExtension on List<BoundingBox> {
  List<BoundingBox> getPreviewBoundingBoxes({
    required Size imageSize,
    required Size previewSize,
  }) {
    final scaleX = previewSize.width / imageSize.width;
    final scaleY = previewSize.height / imageSize.height;

    return map((boundingBox) {
      final left = boundingBox.rect.left * scaleX;
      final top = boundingBox.rect.top * scaleY;
      final width = boundingBox.rect.width * scaleX;
      final height = boundingBox.rect.height * scaleY;

      return BoundingBox(
        rect: Rect.fromLTWH(left, top, width, height),
        confidence: boundingBox.confidence,
        label: boundingBox.label,
      );
    }).toList();
  }
}
