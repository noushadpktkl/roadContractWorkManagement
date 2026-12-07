class Work {
  int? id;
  String name;
  double length;
  double width;
  String workType;
  String materialType;
  String? imagePath;
  /// JSON string, e.g. {"tar":120.5} or {"cement":8,"metal":15} or {"interlock":200}
  String unitsData;
  /// JSON string for actual used, same shape as unitsData
  String actualUnitsData;
  String status;
  int initialWorkers;
  String createdAt;

  Work({
    this.id,
    required this.name,
    required this.length,
    required this.width,
    required this.workType,
    required this.materialType,
    this.imagePath,
    this.unitsData = '{}',
    this.actualUnitsData = '{}',
    this.status = 'Running',
    required this.initialWorkers,
    required this.createdAt,
  });

  /// Total estimated units (sum of all values) — used for progress bar
  double get estimatedUnits {
    final m = _decode(unitsData);
    return m.values.fold<double>(0, (a, b) => a + (b as num).toDouble());
  }

  /// Total actual used units (sum of all values)
  double get actualUnits {
    final m = _decode(actualUnitsData);
    return m.values.fold<double>(0, (a, b) => a + (b as num).toDouble());
  }

  static Map<String, dynamic> _decode(String s) {
    try {
      // Simple manual parse to avoid dart:convert import here
      if (s.isEmpty || s == '{}') return {};
      final cleaned = s.replaceAll('{', '').replaceAll('}', '');
      final map = <String, dynamic>{};
      for (final pair in cleaned.split(',')) {
        final kv = pair.split(':');
        if (kv.length == 2) {
          map[kv[0].trim().replaceAll('"', '')] = double.tryParse(kv[1].trim()) ?? 0;
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'length': length,
    'width': width,
    'work_type': workType,
    'material_type': materialType,
    'image_path': imagePath,
    'units_data': unitsData,
    'actual_units_data': actualUnitsData,
    'status': status,
    'initial_workers': initialWorkers,
    'created_at': createdAt,
  };

  factory Work.fromMap(Map<String, dynamic> m) => Work(
    id: m['id'],
    name: m['name'],
    length: (m['length'] as num).toDouble(),
    width: (m['width'] as num).toDouble(),
    workType: m['work_type'],
    materialType: m['material_type'],
    imagePath: m['image_path'],
    unitsData: (m['units_data'] as String?) ?? '{}',
    actualUnitsData: (m['actual_units_data'] as String?) ?? '{}',
    status: m['status'],
    initialWorkers: m['initial_workers'],
    createdAt: m['created_at'],
  );
}