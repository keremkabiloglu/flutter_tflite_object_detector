import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tflite_object_detector/util/extension/bounding_box_extension.dart';
import 'package:get/state_manager.dart';

import '../controller/home_screen_controller.dart';

class HomeScreen extends GetView<HomeScreenController> {
  static const routeName = '/home';

  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TFLite Object Detector')),
      body: controller.obx(
        (_) => LayoutBuilder(
          builder: (context, constraints) {
            return CameraPreview(
              controller.cameraController,
              child: Obx(
                () => Stack(
                  children:
                      controller.boundingBoxes
                          .getPreviewBoundingBoxes(
                            imageSize: Size(
                              controller
                                  .cameraController
                                  .value
                                  .previewSize!
                                  .height,
                              controller
                                  .cameraController
                                  .value
                                  .previewSize!
                                  .width,
                            ),
                            previewSize: Size(
                              constraints.maxWidth,
                              constraints.maxHeight -
                                  MediaQuery.of(context).padding.top -
                                  kToolbarHeight,
                            ),
                          )
                          .map(
                            (boundingBox) => Positioned(
                              left: boundingBox.rect.left,
                              top: boundingBox.rect.top,
                              width: boundingBox.rect.width,
                              height: boundingBox.rect.height,
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.red,
                                    width: 2,
                                  ),
                                ),
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: Container(
                                    color: Colors.red,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      '${boundingBox.label} ${(boundingBox.confidence * 100).toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
