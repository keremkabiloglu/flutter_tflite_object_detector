import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

extension CameraImageExtension on CameraImage {
  /// Converts the [CameraImage] to an [img.Image] object.
  /// The conversion depends on the format of the image.
  /// Supported formats are:
  /// - YUV420
  /// - BGRA8888
  /// - JPEG
  /// - NV21
  img.Image toImage() {
    img.Image image;
    switch (format.group) {
      case ImageFormatGroup.yuv420:
        image = _convertYUV420ToImage(this);
      case ImageFormatGroup.bgra8888:
        image = _convertBGRA8888ToImage(this);
      case ImageFormatGroup.jpeg:
        image = _convertJPEGToImage(this);
      case ImageFormatGroup.nv21:
        image = _convertNV21ToImage(this);
      default:
        throw Exception('Unsupported image format: $format');
    }
    if (Platform.isAndroid) {
      image = img.copyRotate(image, angle: 90);
    }
    return image;
  }

  static img.Image _convertBGRA8888ToImage(CameraImage cameraImage) {
    final bytes = cameraImage.planes[0].bytes;
    final image = img.Image.fromBytes(
      width: cameraImage.width,
      height: cameraImage.height,
      bytes: bytes.buffer,
      order: img.ChannelOrder.bgra,
    );
    return image;
  }

  static img.Image _convertJPEGToImage(CameraImage cameraImage) {
    final bytes = cameraImage.planes[0].bytes;
    final image = img.decodeImage(bytes);
    return image!;
  }

  static img.Image _convertNV21ToImage(CameraImage cameraImage) {
    final yuvBytes = cameraImage.planes[0].bytes;
    final vuBytes = cameraImage.planes[1].bytes;

    final image = img.Image(
      width: cameraImage.width,
      height: cameraImage.height,
    );

    _convertNV21ToRGB(
      yuvBytes,
      vuBytes,
      cameraImage.width,
      cameraImage.height,
      image,
    );

    return image;
  }

  static void _convertNV21ToRGB(
    Uint8List yuvBytes,
    Uint8List vuBytes,
    int width,
    int height,
    img.Image image,
  ) {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final yIndex = y * width + x;
        final uvIndex = (y >> 1) * (width >> 1) + (x >> 1);

        final yValue = yuvBytes[yIndex];
        final uValue = vuBytes[uvIndex * 2];
        final vValue = vuBytes[uvIndex * 2 + 1];

        final r = yValue + 1.402 * (vValue - 128);
        final g =
            yValue - 0.344136 * (uValue - 128) - 0.714136 * (vValue - 128);
        final b = yValue + 1.772 * (uValue - 128);

        image.setPixelRgba(x, y, r.toInt(), g.toInt(), b.toInt(), 255);
      }
    }
  }

  static img.Image _convertYUV420ToImage(CameraImage cameraImage) {
    final width = cameraImage.width;
    final height = cameraImage.height;

    final uvRowStride = cameraImage.planes[1].bytesPerRow;
    final uvPixelStride = cameraImage.planes[1].bytesPerPixel!;

    final yPlane = cameraImage.planes[0].bytes;
    final uPlane = cameraImage.planes[1].bytes;
    final vPlane = cameraImage.planes[2].bytes;

    final image = img.Image(width: width, height: height);

    var uvIndex = 0;

    for (var y = 0; y < height; y++) {
      var pY = y * width;
      var pUV = uvIndex;

      for (var x = 0; x < width; x++) {
        final yValue = yPlane[pY];
        final uValue = uPlane[pUV];
        final vValue = vPlane[pUV];

        var r = yValue + 1.402 * (vValue - 128);
        var g = yValue - 0.344136 * (uValue - 128) - 0.714136 * (vValue - 128);
        var b = yValue + 1.772 * (uValue - 128);

        r = r.clamp(0, 255);
        g = g.clamp(0, 255);
        b = b.clamp(0, 255);

        image.setPixelRgba(x, y, r.toInt(), g.toInt(), b.toInt(), 255);

        pY++;
        if (x % 2 == 1 && uvPixelStride == 2) {
          pUV += uvPixelStride;
        } else if (x % 2 == 1 && uvPixelStride == 1) {
          pUV++;
        }
      }

      if (y % 2 == 1) {
        uvIndex += uvRowStride;
      }
    }
    return image;
  }
}
