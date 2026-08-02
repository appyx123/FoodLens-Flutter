import 'package:flutter/material.dart';
import 'package:foodlens/controller/classifier_controller.dart';
import 'package:foodlens/ui/result_page.dart';

class HomeController extends ChangeNotifier {
  String? _imagePath;

  String? get imagePath => _imagePath;

  void setImagePath(String? path) {
    _imagePath = path;
    notifyListeners();
  }

  /// Navigates to the result page with real classification data.
  void goToResultPage(BuildContext context, ClassificationResult result) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ResultPage(result: result)),
    );
  }
}
