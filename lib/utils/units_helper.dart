import 'dart:convert';

class UnitsHelper {
  /// Human-readable unit for a material key
  static String unitName(String key) {
    switch (key) {
      case 'tar':
        return 'kg';
      case 'cement':
        return 'ചാക്ക്';
      case 'metal':
        return 'ചട്ടി';
      case 'interlock':
        return 'പീസ്';
      default:
        return '';
    }
  }

  /// Malayalam label for a material key
  static String label(String key) {
    switch (key) {
      case 'tar':
        return 'ടാർ';
      case 'cement':
        return 'സിമന്റ്';
      case 'metal':
        return 'മെറ്റൽ';
      case 'interlock':
        return 'ഇന്റർലോക്ക്';
      default:
        return key;
    }
  }

  /// Which keys does a material use?
  static List<String> keysFor(String materialType) {
    switch (materialType) {
      case 'Tar':
        return ['tar'];
      case 'Concrete':
        return ['cement', 'metal'];
      case 'Interlock':
        return ['interlock'];
      default:
        return [];
    }
  }

  static Map<String, double> decode(String json) {
    if (json.isEmpty) return {};
    try {
      final m = jsonDecode(json) as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, (v as num).toDouble()));
    } catch (_) {
      return {};
    }
  }

  static String encode(Map<String, double> map) {
    final obj = <String, dynamic>{};
    map.forEach((k, v) => obj[k] = double.parse(v.toStringAsFixed(2)));
    return jsonEncode(obj);
  }

  /// Compute estimated units from settings for a given material + area
  static Map<String, double> computeEstimated({
    required String materialType,
    required double area,
    required double tarPerSqm,
    required double cementPerSqm,
    required double metalPerSqm,
    required double interlockPerSqm,
  }) {
    switch (materialType) {
      case 'Tar':
        return {'tar': area * tarPerSqm};
      case 'Concrete':
        return {
          'cement': area * cementPerSqm,
          'metal': area * metalPerSqm,
        };
      case 'Interlock':
        return {'interlock': area * interlockPerSqm};
      default:
        return {};
    }
  }
}