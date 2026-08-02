import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:submission/controller/home_controller.dart';
import 'package:submission/controller/classifier_controller.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Food Recognizer App'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: const _HomeBody(),
        ),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody();

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    // Extract theme color before async gap to avoid use_build_context_synchronously
    final toolbarColor = Theme.of(context).colorScheme.inversePrimary;
    try {
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.camera,
      );
      if (pickedFile != null) {
        final croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop Image',
              toolbarColor: toolbarColor,
              toolbarWidgetColor: Colors.black,
              initAspectRatio: CropAspectRatioPreset.square,
              lockAspectRatio: true,
            ),
            IOSUiSettings(title: 'Crop Image'),
          ],
        );

        if (croppedFile != null && context.mounted) {
          context.read<HomeController>().setImagePath(croppedFile.path);
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengambil gambar: $e')));
      }
    }
  }

  Future<void> _analyzeImage(BuildContext context) async {
    final homeController = context.read<HomeController>();
    final classifierController = context.read<ClassifierController>();
    final imagePath = homeController.imagePath;

    if (imagePath == null || imagePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please take a photo first before analyzing.'),
        ),
      );
      return;
    }

    final result = await classifierController.classify(imagePath);

    if (!context.mounted) return;

    if (result != null) {
      homeController.goToResultPage(context, result);
    } else if (classifierController.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(classifierController.error!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final classifier = context.watch<ClassifierController>();

    return Stack(
      children: [
        // Main content
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              vertical: 24.0,
              horizontal: 16.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                Center(
                  child: GestureDetector(
                    onTap: () => _pickImage(context),
                    child: context.watch<HomeController>().imagePath != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.file(
                              File(context.watch<HomeController>().imagePath!),
                              width: 300,
                              height: 300,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.camera_alt,
                                size: 80,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Tap to take a photo',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 60),
                if (classifier.error != null)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      classifier.error!,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.red),
                    ),
                  ),
                FilledButton.tonal(
                  onPressed: classifier.isLoading
                      ? null
                      : () => _analyzeImage(context),
                  child: Text(
                    classifier.isLoading ? 'Analyzing...' : 'Analyze',
                  ),
                ),
              ],
            ),
          ),
        ),
        // Loading overlay — proves UI thread is NOT blocked
        if (classifier.isLoading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.4),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Classifying food...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
