import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:submission/controller/meal.dart';

/// Service for fetching meal data from TheMealDB free API.
class MealService {
  static const _baseUrl = 'https://www.themealdb.com/api/json/v1/1/search.php';
  static const _timeout = Duration(seconds: 10);

  /// Searches MealDB by meal name.
  ///
  /// Returns the first matching [Meal], or `null` if no results found.
  /// Throws an [Exception] on network errors or timeout.
  static Future<Meal?> searchByName(String name) async {
    final uri = Uri.parse('$_baseUrl?s=${Uri.encodeComponent(name)}');

    try {
      final response = await http.get(uri).timeout(_timeout);

      if (response.statusCode != 200) {
        throw Exception('MealDB API error: HTTP ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final meals = data['meals'];

      // API returns {"meals": null} when no results found
      if (meals == null || meals is! List || meals.isEmpty) {
        return null;
      }

      return Meal.fromJson(meals[0] as Map<String, dynamic>);
    } on http.ClientException catch (e) {
      throw Exception('Network error: $e');
    } on FormatException catch (e) {
      throw Exception('Invalid API response: $e');
    }
  }
}
