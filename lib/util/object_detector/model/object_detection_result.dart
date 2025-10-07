import 'bounding_box.dart';

class ObjectDetectionResult {
  final int processTimeInMs;
  final List<BoundingBox> detections;

  ObjectDetectionResult({
    required this.processTimeInMs,
    required this.detections,
  });
}
