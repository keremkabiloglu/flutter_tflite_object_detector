import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

extension ImageExtension on img.Image {
  img.Image crop({
    required int x,
    required int y,
    required int width,
    required int height,
  }) => img.copyCrop(this, x: x, y: y, width: width, height: height);

  Uint8List encodeJpeg() {
    final jpeg = img.encodeJpg(this, quality: 100);
    return jpeg;
  }

  BinaryBitmap toBinaryBitmap() {
    final source = RGBLuminanceSource(width, height, buffer.asInt32List());
    return BinaryBitmap(GlobalHistogramBinarizer(source));
  }

  /// Converts the image to a Uint8List of RGB values as float32.
  /// The image is resized to the specified input size.
  /// The input size is the width and height of the resized image.
  /// The default input size is 640.
  Uint8List toInputTensor({int inputSize = 640}) {
    final resized = img.copyResize(
      this,
      width: inputSize,
      height: inputSize,
      maintainAspect: true,
      interpolation: img.Interpolation.average,
    );

    // Create a Float32List to store the RGB values
    final buffer = Float32List(inputSize * inputSize * 3);

    int index = 0;
    for (int i = 0; i < inputSize; i++) {
      for (int j = 0; j < inputSize; j++) {
        final pixel = resized.getPixel(j, i);
        buffer[index++] = pixel.rNormalized.toDouble();
        buffer[index++] = pixel.gNormalized.toDouble();
        buffer[index++] = pixel.bNormalized.toDouble();
      }
    }

    // Convert Float32List to Uint8List
    return buffer.buffer.asUint8List();
  }
}
