import 'dart:convert';
import 'package:http/http.dart' as http;

class ScannedFoodProduct {
  final String barcode;
  final String productName;
  final String servingLabel;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const ScannedFoodProduct({
    required this.barcode,
    required this.productName,
    required this.servingLabel,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });
}

class OpenFoodFactsService {
  static Future<ScannedFoodProduct?> fetchByBarcode(String rawBarcode) async {
    final barcode = rawBarcode.trim();
    if (barcode.isEmpty) return null;

    final uri = Uri.parse(
      'https://world.openfoodfacts.org/api/v2/product/$barcode.json'
      '?fields=product_name,brands,serving_size,nutriments',
    );

    final response = await http.get(
      uri,
      headers: {'User-Agent': 'FitTrackAI-Flutter/1.0'},
    );

    if (response.statusCode != 200) {
      throw Exception('Open Food Facts lookup failed (${response.statusCode}).');
    }

    final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
    final status = jsonMap['status'] as int? ?? 0;
    if (status != 1 || jsonMap['product'] == null) {
      return null;
    }

    final product = jsonMap['product'] as Map<String, dynamic>;
    final nutriments =
        (product['nutriments'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    final rawName = (product['product_name'] as String?)?.trim() ?? '';
    final brand = (product['brands'] as String?)?.split(',').first.trim() ?? '';
    final displayName = [
      if (brand.isNotEmpty) brand,
      rawName.isNotEmpty ? rawName : 'Scanned Item ($barcode)',
    ].join(' - ');

    final servingSize = (product['serving_size'] as String?)?.trim() ?? '';
    final hasServing = nutriments['energy-kcal_serving'] != null ||
        nutriments['proteins_serving'] != null;

    double readMacro(String baseKey) {
      final key = hasServing ? '${baseKey}_serving' : '${baseKey}_100g';
      final val = nutriments[key];
      if (val is num) return val.toDouble();
      return double.tryParse(val?.toString() ?? '') ?? 0.0;
    }

    return ScannedFoodProduct(
      barcode: barcode,
      productName: displayName,
      servingLabel: hasServing && servingSize.isNotEmpty
          ? 'Per serving ($servingSize)'
          : 'Per 100g',
      calories: readMacro('energy-kcal'),
      proteinG: readMacro('proteins'),
      carbsG: readMacro('carbohydrates'),
      fatG: readMacro('fat'),
    );
  }
}