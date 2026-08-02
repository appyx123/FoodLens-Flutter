import 'dart:io';
import 'package:flutter/material.dart';
import 'package:submission/controller/classifier_controller.dart';
import 'package:submission/controller/meal.dart';
import 'package:submission/controller/meal_service.dart';
import 'package:submission/widget/classification_item.dart';

class ResultPage extends StatelessWidget {
  final ClassificationResult result;

  const ResultPage({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Result Page'),
      ),
      body: SafeArea(child: _ResultBody(result: result)),
    );
  }
}

class _ResultBody extends StatefulWidget {
  final ClassificationResult result;

  const _ResultBody({required this.result});

  @override
  State<_ResultBody> createState() => _ResultBodyState();
}

class _ResultBodyState extends State<_ResultBody> {
  bool _isLoadingMeal = true;
  Meal? _meal;
  String? _mealError;

  @override
  void initState() {
    super.initState();
    _fetchMealData();
  }

  Future<void> _fetchMealData() async {
    setState(() {
      _isLoadingMeal = true;
      _mealError = null;
    });

    try {
      final meal = await MealService.searchByName(widget.result.label);
      if (mounted) {
        setState(() {
          _meal = meal;
          _isLoadingMeal = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mealError = e.toString();
          _isLoadingMeal = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // === ML Prediction Section (always shown) ===
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(widget.result.imagePath),
              height: 250,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
          ClassificatioinItem(
            item: widget.result.label,
            value: widget.result.confidencePercent,
          ),
          const Divider(),

          // === MealDB Section ===
          if (_isLoadingMeal)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_mealError != null)
            _buildErrorCard(theme)
          else if (_meal != null)
            _buildRecipeSection(theme)
          else
            _buildNotFoundCard(theme),
        ],
      ),
    );
  }

  /// Card shown when MealDB returns no results for the predicted food name.
  Widget _buildNotFoundCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.grey),
            const SizedBox(height: 8),
            Text(
              'Recipe for "${widget.result.label}" not found in database.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  /// Card shown when a network/parse error occurs, with a retry button.
  Widget _buildErrorCard(ThemeData theme) {
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              Icons.wifi_off,
              size: 48,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(height: 8),
            Text(
              'Failed to load recipe data.\n$_mealError',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _fetchMealData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  /// Full recipe section with thumbnail, ingredients, and instructions.
  Widget _buildRecipeSection(ThemeData theme) {
    final meal = _meal!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Recipe header
        Text(
          meal.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        // Recipe thumbnail
        if (meal.thumbnail != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              meal.thumbnail!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        const SizedBox(height: 16),

        // Ingredients
        if (meal.ingredients.isNotEmpty) ...[
          Text(
            'Ingredients',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...meal.ingredients.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• '),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Instructions
        if (meal.instructions != null &&
            meal.instructions!.trim().isNotEmpty) ...[
          Text(
            'Instructions',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(meal.instructions!.trim(), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 24),
        ],
      ],
    );
  }
}
