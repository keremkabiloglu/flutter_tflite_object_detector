import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../extension/image_extension.dart';
import 'model/bounding_box.dart';
import 'model/object_detection_result.dart';

class ObjectDetector {
  ObjectDetectorState _state = ObjectDetectorState.busy;
  late final String _modelPath;
  late final List<String> _labels;
  late final List<int> _inputShape;
  late List<List<List<double>>> _outputBuffer;
  Interpreter? _interpreter;
  ObjectDetector({required String modelPath, required List<String> labels}) {
    _modelPath = modelPath;
    _labels = labels;
  }

  ObjectDetectorState get state => _state;

  /// Detects objects in the given image.
  ///
  /// The [image] parameter is the image to be processed.
  ///
  /// The [threshold] parameter is the minimum confidence score for a detection to be considered valid.
  ///
  /// The [iouThreshold] parameter is the minimum Intersection over Union (IoU) score for a detection to be considered valid.
  ///
  /// The [detectObjects] method is a synchronous method that returns an [ObjectDetectionResult].
  ///
  /// The [detectObjectsAsync] method is an asynchronous method that returns a [Future] of [ObjectDetectionResult].
  ObjectDetectionResult detectObjects(
    img.Image image, {
    double threshold = .5,
    double iouThreshold = .5,
  }) {
    return _runInterface({
      'state': state,
      'image': image,
      'interpreter': _interpreter!,
      'inputShape': _inputShape,
      'output': _outputBuffer,
      'labels': _labels,
      'threshold': threshold,
      'iouThreshold': iouThreshold,
    });
  }

  /// Detects objects in the given image asynchronously.
  ///
  /// The [image] parameter is the image to be processed.
  ///
  /// The [threshold] parameter is the minimum confidence score for a detection to be considered valid.
  ///
  /// The [iouThreshold] parameter is the minimum Intersection over Union (IoU) score for a detection to be considered valid.
  ///
  /// The [detectObjectsAsync] method is an asynchronous method that returns a [Future] of [ObjectDetectionResult].
  ///
  /// The [compute] function is used to run the detection in a separate isolate.
  Future<ObjectDetectionResult> detectObjectsAsync(
    img.Image image, {
    double threshold = .5,
    double iouThreshold = .5,
  }) async {
    final args = {
      'state': state,
      'image': image,
      'interpreter': _interpreter!,
      'inputShape': _inputShape,
      'output': _outputBuffer,
      'labels': _labels,
      'threshold': threshold,
      'iouThreshold': iouThreshold,
    };
    return await compute(_runInterface, args);
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }

  Future<void> initialize() async {
    final options = InterpreterOptions();
    options.threads = Platform.numberOfProcessors ~/ 2;
    _interpreter = await Interpreter.fromAsset(_modelPath, options: options);
    _inputShape = _interpreter!.getInputTensor(0).shape;
    final outputShape = _interpreter!.getOutputTensor(0).shape;
    _outputBuffer = List.generate(
      outputShape[0],
      (_) => List.generate(
        outputShape[1],
        (_) => List.filled(outputShape[2], 0.0),
      ),
    );
    _state = ObjectDetectorState.idle;
  }

  static List<BoundingBox> _extractBoundingBoxes(
    List<List<List<double>>> output,
    List<String> labels,
    double confidenceThreshold,
    int inputWidth,
    int inputHeight,
    int originalWidth,
    int originalHeight,
  ) {
    final aspectRatioInput = inputWidth / inputHeight;
    final aspectRatioOriginal = originalWidth / originalHeight;

    double offsetX = 0, offsetY = 0;
    double scale;
    if (aspectRatioOriginal > aspectRatioInput) {
      scale = inputWidth / originalWidth;
      offsetY = (inputHeight - originalHeight * scale) / 2;
    } else {
      scale = inputHeight / originalHeight;
      offsetX = (inputWidth - originalWidth * scale) / 2;
    }

    final detections = output[0];
    final boxes = <BoundingBox>[];

    for (var i = 0; i < detections[0].length; i++) {
      final classConfidences = List.generate(
        labels.length,
        (j) => detections[4 + j][i],
      );
      final classIndex = classConfidences.indexWhere(
        (conf) => conf == classConfidences.reduce(max),
      );
      final confidence = classConfidences[classIndex];
      if (confidence < confidenceThreshold) {
        continue;
      }
      var xCenter = detections[0][i];
      var yCenter = detections[1][i];
      var width = detections[2][i];
      var height = detections[3][i];

      xCenter = (xCenter - offsetX) / scale;
      yCenter = (yCenter - offsetY) / scale;
      width /= scale;
      height /= scale;

      boxes.add(
        BoundingBox(
          rect: Rect.fromCenter(
            center: Offset(xCenter, yCenter),
            width: width,
            height: height,
          ),
          confidence: confidence,
          label: labels[classIndex],
        ),
      );
    }
    return boxes;
  }

  static double _iou(BoundingBox box1, BoundingBox box2) {
    final x1 = max(box1.rect.left, box2.rect.left);
    final y1 = max(box1.rect.top, box2.rect.top);
    final x2 = min(
      box1.rect.left + box1.rect.width,
      box2.rect.left + box2.rect.width,
    );
    final y2 = min(
      box1.rect.top + box1.rect.height,
      box2.rect.top + box2.rect.height,
    );
    final intersection = max(0, x2 - x1) * max(0, y2 - y1);
    final area1 = box1.rect.width * box1.rect.height;
    final area2 = box2.rect.width * box2.rect.height;
    final union = area1 + area2 - intersection;
    return intersection / union;
  }

  static List<BoundingBox> _nonMaxSuppression(
    List<BoundingBox> boxes,
    double iouThreshold,
  ) {
    boxes.sort((a, b) => b.confidence.compareTo(a.confidence));
    final finalBoxes = <BoundingBox>[];

    while (boxes.isNotEmpty) {
      final bestBox = boxes.removeAt(0);
      finalBoxes.add(bestBox);
      boxes.removeWhere((box) => _iou(bestBox, box) > iouThreshold);
    }
    return finalBoxes;
  }

  static ObjectDetectionResult _runInterface(Map<String, dynamic> args) {
    final state = args['state'] as ObjectDetectorState;
    final interpreter = args['interpreter'] as Interpreter?;
    if (interpreter == null) {
      throw Exception('Interpreter is not initialized');
    }
    if (state == ObjectDetectorState.busy) {
      throw Exception('Object detector is busy');
    }
    final threshold = args['threshold'] as double;
    final iouThreshold = args['iouThreshold'] as double;
    if (threshold < 0 || threshold > 1) {
      throw Exception('Threshold must be between 0 and 1');
    }
    if (iouThreshold < 0 || iouThreshold > 1) {
      throw Exception('IoU threshold must be between 0 and 1');
    }
    final image = args['image'] as img.Image;
    var output = args['output'] as List<List<List<double>>>;

    final inputShape = args['inputShape'] as List<int>;
    final labels = args['labels'] as List<String>;
    final startTime = DateTime.now();
    var input = image.toInputTensor(inputSize: inputShape[1]);
    interpreter.run(input, output);
    final endTime = DateTime.now();
    input = Uint8List.fromList([]);
    final processTimeInMs = endTime.difference(startTime).inMilliseconds;
    final boundingBoxes = _nonMaxSuppression(
      _extractBoundingBoxes(
        output,
        labels,
        threshold,
        inputShape[1],
        inputShape[2],
        image.width,
        image.height,
      ),
      iouThreshold,
    );
    return ObjectDetectionResult(
      processTimeInMs: processTimeInMs,
      detections: boundingBoxes,
    );
  }
}

enum ObjectDetectorState { busy, idle }
