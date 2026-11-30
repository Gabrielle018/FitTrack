import 'dart:convert';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

class ScannedMealEstimate {
  final String foodName;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String breakdown;

  const ScannedMealEstimate({
    required this.foodName,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.breakdown,
  });

  factory ScannedMealEstimate.fromJson(Map<String, dynamic> json) {
    double asDouble(dynamic v) {
      if (v is num) return v.toDouble();
      return double.tryParse(v?.toString() ?? '') ?? 0;
    }

    return ScannedMealEstimate(
      foodName: (json['foodName'] ?? json['food_name'] ?? 'Scanned Meal')
          .toString()
          .trim(),
      calories: asDouble(json['calories']),
      proteinG: asDouble(json['proteinG'] ?? json['protein_g']),
      carbsG: asDouble(json['carbsG'] ?? json['carbs_g']),
      fatG: asDouble(json['fatG'] ?? json['fat_g']),
      breakdown: (json['breakdown'] ?? '').toString().trim(),
    );
  }
}

class MealPhotoScannerService {
  static Future<ScannedMealEstimate> analyzeBytes({
    required Uint8List bytes,
    String mimeType = 'image/jpeg',
    String? mealContext,
  }) async {
    final client = Supabase.instance.client;
    final response = await client.functions.invoke(
      'analyze-meal-photo',
      body: {
        'imageBase64': base64Encode(bytes),
        'mimeType': mimeType,
        if (mealContext != null && mealContext.trim().isNotEmpty)
          'mealContext': mealContext.trim(),
      },
    );

    if (response.status != 200) {
      final data = response.data;
      final errMsg = data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Meal photo analysis failed (${response.status}).';
      throw Exception(errMsg);
    }

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ScannedMealEstimate.fromJson(data);
    }
    if (data is Map) {
      return ScannedMealEstimate.fromJson(Map<String, dynamic>.from(data));
    }
    if (data is String) {
      return ScannedMealEstimate.fromJson(
        jsonDecode(data) as Map<String, dynamic>,
      );
    }

    throw Exception('Unexpected response format from meal scanner.');
  }
}