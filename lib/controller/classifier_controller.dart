// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// Holds the result of a food classification inference.
class ClassificationResult {
  final String label;
  final double confidence;
  final String imagePath;

  const ClassificationResult({
    required this.label,
    required this.confidence,
    required this.imagePath,
  });

  String get confidencePercent => '${(confidence * 100).toStringAsFixed(2)}%';
}

/// Data bundle passed into the background isolate for inference.
/// All fields must be serializable (no Flutter-framework objects).
class _InferenceRequest {
  final Uint8List modelBuffer;
  final Uint8List imageBytes;
  final List<String> labels;

  const _InferenceRequest({
    required this.modelBuffer,
    required this.imageBytes,
    required this.labels,
  });
}

/// Raw result returned from the background isolate.
class _InferenceResponse {
  final String label;
  final double confidence;
  final String? error;

  const _InferenceResponse({required this.label, required this.confidence})
    : error = null;

  const _InferenceResponse.error(String message)
    : label = '',
      confidence = 0.0,
      error = message;
}

/// Controller that manages TFLite model loading and inference in a
/// background isolate to keep the UI thread responsive.
///
/// Usage:
/// 1. Call [init] once at app startup to pre-load model bytes and labels.
/// 2. Call [classify] with the path to a cropped image file.
/// 3. Listen to [isLoading], [result], and [error] for UI updates.
class ClassifierController extends ChangeNotifier {
  static const _modelPath = 'assets/models/1.tflite';
  static const _labelsPath = 'assets/models/probability-labels-en.txt';

  Uint8List? _modelBuffer;
  List<String> _labels = [];

  bool _isInitialized = false;
  bool _isLoading = false;
  String? _error;
  ClassificationResult? _result;

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ClassificationResult? get result => _result;

  /// Pre-loads the model bytes and label list from assets.
  /// Must be called before [classify]. Safe to call multiple times
  /// (subsequent calls are no-ops).
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      print('[Classifier] Loading model bytes...');
      final modelData = await rootBundle.load(_modelPath);
      _modelBuffer = modelData.buffer.asUint8List();
      print('[Classifier] Model bytes loaded: ${_modelBuffer!.length} bytes');

      print('[Classifier] Loading labels...');
      final labelsData = await rootBundle.loadString(_labelsPath);
      _labels = labelsData
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .toList();
      print('[Classifier] Loaded ${_labels.length} labels');

      _isInitialized = true;
    } catch (e) {
      _error = 'Failed to load model: $e';
      print('[Classifier] ERROR: $_error');
      notifyListeners();
    }
  }

  /// Runs food classification on the image at [imagePath].
  ///
  /// The heavy work (image decoding, resizing, normalization, and TFLite
  /// inference) all runs inside a background isolate via [Isolate.run].
  /// The UI thread only reads the file bytes and sends/receives data.
  Future<ClassificationResult?> classify(String imagePath) async {
    if (!_isInitialized || _modelBuffer == null) {
      _error = 'Model not initialized. Please wait and try again.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _error = null;
    _result = null;
    notifyListeners();

    try {
      // Read image file on main thread (fast I/O, not CPU-bound)
      final imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        throw Exception('Image file not found: $imagePath');
      }
      final imageBytes = await imageFile.readAsBytes();
      print('[Classifier] Image bytes read: ${imageBytes.length} bytes');

      // Run all CPU-heavy work in a background isolate
      final stopwatch = Stopwatch()..start();

      // FIX BUG 1: Create request object OUTSIDE the closure.
      // This prevents the closure from implicitly capturing `this`
      // (the ClassifierController/ChangeNotifier instance) which is unsendable.
      final request = _InferenceRequest(
        modelBuffer: _modelBuffer!,
        imageBytes: imageBytes,
        labels: _labels,
      );

      final response = await Isolate.run(() => _runInference(request));

      stopwatch.stop();
      print(
        '[Classifier] Isolate inference took: '
        '${stopwatch.elapsedMilliseconds}ms',
      );

      if (response.error != null) {
        throw Exception(response.error);
      }

      _result = ClassificationResult(
        label: response.label,
        confidence: response.confidence,
        imagePath: imagePath,
      );
      print(
        '[Classifier] ✅ Result: "${_result!.label}" '
        '(${_result!.confidencePercent})',
      );
      return _result;
    } catch (e) {
      _error = 'Classification failed: $e';
      print('[Classifier] ERROR: $_error');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears any previous result and error state.
  void reset() {
    _result = null;
    _error = null;
    notifyListeners();
  }

  /// Top-level static function that runs entirely inside a background isolate.
  /// Cannot access any Flutter framework APIs (rootBundle, BuildContext, etc).
  static _InferenceResponse _runInference(_InferenceRequest request) {
    try {
      // 1. Create interpreter from buffer (inside isolate)
      final interpreter = Interpreter.fromBuffer(request.modelBuffer);
      final outputShape = interpreter.getOutputTensor(0).shape;
      final inputType = interpreter.getInputTensor(0).type;
      final outputType = interpreter.getOutputTensor(0).type;
      print('[Classifier:Isolate] Interpreter created from buffer');
      print(
        '[Classifier:Isolate] Input tensor type: $inputType, shape: ${interpreter.getInputTensor(0).shape}',
      );
      print(
        '[Classifier:Isolate] Output tensor type: $outputType, shape: $outputShape',
      );

      // 2. Decode and preprocess image
      final image = img.decodeImage(request.imageBytes);
      if (image == null) {
        interpreter.close();
        return const _InferenceResponse.error('Failed to decode image');
      }
      print(
        '[Classifier:Isolate] Image decoded: '
        '${image.width}x${image.height}',
      );

      // Resize to 224x224 (model input requirement)
      final resized = img.copyResize(image, width: 224, height: 224);

      // 3. Build input tensor [1, 224, 224, 3]
      Object input;
      if (inputType == TensorType.uint8) {
        // Quantized uint8 model expects raw pixel values [0-255]
        final uint8Input = <List<List<List<int>>>>[];
        final imageInput = <List<List<int>>>[];
        for (int y = 0; y < 224; y++) {
          final row = <List<int>>[];
          for (int x = 0; x < 224; x++) {
            final pixel = resized.getPixel(x, y);
            row.add(<int>[pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()]);
          }
          imageInput.add(row);
        }
        uint8Input.add(imageInput);
        input = uint8Input;
      } else {
        // Float32 model expects normalized values [0, 1]
        final floatInput = <List<List<List<double>>>>[];
        final imageInput = <List<List<double>>>[];
        for (int y = 0; y < 224; y++) {
          final row = <List<double>>[];
          for (int x = 0; x < 224; x++) {
            final pixel = resized.getPixel(x, y);
            row.add(<double>[
              pixel.r.toDouble() / 255.0,
              pixel.g.toDouble() / 255.0,
              pixel.b.toDouble() / 255.0,
            ]);
          }
          imageInput.add(row);
        }
        floatInput.add(imageInput);
        input = floatInput;
      }

      // 4. Prepare output tensor [1, numClasses]
      final numClasses = outputShape[1];
      Object output;
      if (outputType == TensorType.uint8) {
        output = List.generate(1, (_) => List.filled(numClasses, 0));
      } else {
        output = List.generate(1, (_) => List.filled(numClasses, 0.0));
      }

      // 5. Run inference
      print('[Classifier:Isolate] Running inference...');
      interpreter.run(input, output);
      print('[Classifier:Isolate] Inference complete');

      // 6. Find top prediction & handle Dequantization if needed
      final probabilities = <double>[];
      if (outputType == TensorType.uint8) {
        final outParams = interpreter.getOutputTensor(0).params;
        final scale = outParams.scale;
        final zeroPoint = outParams.zeroPoint;
        final uint8Output = output as List<List<int>>;
        for (int i = 0; i < numClasses; i++) {
          final intVal = uint8Output[0][i];
          // Dequantize: (value - zeroPoint) * scale
          probabilities.add((intVal - zeroPoint) * scale);
        }
      } else {
        final floatOutput = output as List<List<double>>;
        for (int i = 0; i < numClasses; i++) {
          probabilities.add(floatOutput[0][i]);
        }
      }

      double maxScore = -1;
      int maxIndex = -1;
      for (int i = 0; i < probabilities.length; i++) {
        if (probabilities[i] > maxScore) {
          maxScore = probabilities[i];
          maxIndex = i;
        }
      }

      final topLabel = (maxIndex >= 0 && maxIndex < request.labels.length)
          ? request.labels[maxIndex]
          : 'Unknown (index $maxIndex)';

      // Log top 5 for debugging
      final indexed = List.generate(
        probabilities.length,
        (i) => MapEntry(i, probabilities[i]),
      );
      indexed.sort((a, b) => b.value.compareTo(a.value));
      print('[Classifier:Isolate] Top 5 predictions:');
      for (int i = 0; i < 5 && i < indexed.length; i++) {
        final idx = indexed[i].key;
        final score = (indexed[i].value * 100).toStringAsFixed(2);
        final name = (idx < request.labels.length)
            ? request.labels[idx]
            : 'Unknown';
        print('[Classifier:Isolate]   ${i + 1}. "$name" ($score%)');
      }

      interpreter.close();

      return _InferenceResponse(label: topLabel, confidence: maxScore);
    } catch (e) {
      return _InferenceResponse.error('Inference error: $e');
    }
  }
}
