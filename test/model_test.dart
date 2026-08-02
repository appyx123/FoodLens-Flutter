import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

void main() {
  test('Check model tensors', () {
    final modelFile = File('assets/models/1.tflite');
    final interpreter = Interpreter.fromBuffer(modelFile.readAsBytesSync());
    debugPrint('Input tensor type: ${interpreter.getInputTensor(0).type}');
    debugPrint('Input tensor shape: ${interpreter.getInputTensor(0).shape}');
    debugPrint('Output tensor type: ${interpreter.getOutputTensor(0).type}');
    debugPrint('Output tensor shape: ${interpreter.getOutputTensor(0).shape}');

    // Also print quantization params if possible
    try {
      final outParams = interpreter.getOutputTensor(0).params;
      debugPrint('Output quant params: $outParams');
    } catch (e) {
      debugPrint('No out quant params');
    }
  });
}
