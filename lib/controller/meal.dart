/// Data model for a meal from TheMealDB API.
class Meal {
  final String name;
  final String? thumbnail;
  final String? instructions;
  final List<String> ingredients;

  const Meal({
    required this.name,
    this.thumbnail,
    this.instructions,
    this.ingredients = const [],
  });

  /// Parses a single meal entry from MealDB JSON response.
  ///
  /// Combines strIngredient1-20 with strMeasure1-20 into a clean
  /// list, skipping any empty or null entries.
  factory Meal.fromJson(Map<String, dynamic> json) {
    final ingredients = <String>[];

    for (int i = 1; i <= 20; i++) {
      final ingredient = json['strIngredient$i'];
      final measure = json['strMeasure$i'];

      // Skip null, empty, or whitespace-only values
      final ingredientStr = (ingredient is String) ? ingredient.trim() : '';
      final measureStr = (measure is String) ? measure.trim() : '';

      if (ingredientStr.isNotEmpty) {
        if (measureStr.isNotEmpty) {
          ingredients.add('$measureStr — $ingredientStr');
        } else {
          ingredients.add(ingredientStr);
        }
      }
    }

    return Meal(
      name: json['strMeal'] as String? ?? 'Unknown',
      thumbnail: json['strMealThumb'] as String?,
      instructions: json['strInstructions'] as String?,
      ingredients: ingredients,
    );
  }
}
