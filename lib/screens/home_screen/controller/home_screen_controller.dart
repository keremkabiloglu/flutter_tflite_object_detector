import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../util/extension/camera_image_extension.dart';
import '../../../util/object_detector/model/bounding_box.dart';
import '../../../util/object_detector/object_detector.dart';

class HomeScreenController extends GetxController with StateMixin<bool> {
  late final CameraController cameraController;
  late final ObjectDetector _objectDetector;
  bool _isBusy = false;
  final RxList<BoundingBox> boundingBoxes = <BoundingBox>[].obs;

  @override
  void onInit() {
    futurize(initialize);
    super.onInit();
  }

  Future<bool> initialize() async {
    await _initCamera();
    await _initObjectDetector();
    cameraController.startImageStream(_onCaptureImage);
    return true;
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    cameraController = CameraController(
      cameras.first,
      ResolutionPreset.high,
      fps: 24,
      enableAudio: false,
    );
    await cameraController.initialize();
  }

  Future<void> _initObjectDetector() async {
    _objectDetector = ObjectDetector(
      modelPath: 'assets/models/best_simplified_float16.tflite',
      labels: ['domates'],
    );
    await _objectDetector.initialize();
  }

  void _onCaptureImage(CameraImage image) {
    if (_isBusy || _objectDetector.state != ObjectDetectorState.idle) return;
    _isBusy = true;
    final args = {'image': image, 'objectDetector': _objectDetector};
    compute(_processImage, args)
        .then((boundingBoxes) {
          _isBusy = false;
          this.boundingBoxes.assignAll(boundingBoxes ?? []);
        })
        .catchError((error) {
          _isBusy = false;
          debugPrint('Error processing image: $error');
        });
  }

  static List<BoundingBox>? _processImage(Map<String, dynamic> args) {
    final cameraImage = args['image'] as CameraImage;
    final objectDetector = args['objectDetector'] as ObjectDetector;

    try {
      var image = cameraImage.toImage();

      final objectdetectionResult = objectDetector.detectObjects(image);

      return objectdetectionResult.detections;
    } catch (e) {
      debugPrint('Error in _processImage: $e');
      return null;
    }
  }
}
