# Flutter real-time YOLO object detector (TFLite)

Real-time object detection in Flutter using a YOLO-based model converted to TensorFlow Lite.
This repository demonstrates camera input processing, model inference with TFLite, and an example of using a Flutter Isolate to offload heavier work (post-processing / decoding) from the main UI thread.

Author: Abdul Kerem Kabiloğlu

## Highlights

- Real-time camera feed processing in Flutter
- YOLO-style object detection model in TFLite (float16) located at `assets/models/best_simplified_float16.tflite`
- Example using a background isolate for frame processing to keep the UI smooth
- Tips for optimizing performance (delegates, batching, resizing)

## Project structure (important files)

- `lib/` — Flutter app source
- `assets/models/` — contains the TFLite model (`best_simplified_float16.tflite`)

## How it works (high level)

1. The app grabs camera frames from the `camera` plugin.
2. Frames are preprocessed (resize, normalize) to match the model input.
3. Inference runs via `tflite_flutter` on the main isolate or a background isolate / delegate.
4. Post-processing decodes YOLO outputs (boxes, classes, scores) and applies NMS (non-maximum suppression).
5. Results are painted on the camera preview overlay.

## Flutter Isolate example (concept)

Using an isolate helps keep the UI responsive by moving CPU-heavy post-processing off the main thread.
Below is a compact conceptual example using `compute` (Flutter built-in) to run post-processing in a background isolate.

```dart
// main isolate: send inference output (raw tensors) to a background function
import 'package:flutter/foundation.dart';

// Raw outputs could be a Float32List, a Map, or a serializable structure
Future<List<Detection>> runPostProcessingInIsolate(Map<String, dynamic> rawOutputs) async {
	// compute runs the provided function in a separate isolate
	final detections = await compute(_decodeAndNms, rawOutputs);
	return detections as List<Detection>;
}

// This function runs in the background isolate
List<Detection> _decodeAndNms(Map<String, dynamic> raw) {
	// ... decode YOLO tensors to boxes + scores + classes
	// ... run NMS
	// Return a lightweight list of Detection DTOs
	return [];
}

class Detection {
	final double x, y, w, h, score;
	final int classIndex;
	Detection(this.x, this.y, this.w, this.h, this.score, this.classIndex);
}
```

## Performance tips

- Use a delegate where possible:
  - Android: GPU delegate or NNAPI can speed up inference.
  - iOS: Metal/GPU delegate may help.
- Resize frames to the model's expected input size before inference (reduces work).
- Use float16 models (like the included one) to reduce memory bandwidth and improve speed on supported hardware.
- Run post-processing (box decoding + NMS) in an isolate to keep frames and UI smooth.
- Reduce preview FPS or skip frames if inference can't keep up.

## Model details

- The included model is a YOLO-style model exported to TFLite float16: `assets/models/best_simplified_float16.tflite`.
- Before swapping the model, ensure the input tensor shape, normalization, and output decoding logic in your Flutter code match the model architecture.

For Android performance improvements, enable the GPU delegate or configure NNAPI in your TFLite interpreter options. For iOS, consider the Metal delegate when available.

## Credits

This repository and the isolate example were prepared by Abdul Kerem Kabiloğlu.
