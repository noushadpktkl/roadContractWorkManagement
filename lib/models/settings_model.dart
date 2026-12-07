class AppSettings {
  double tarPerSqm;
  double cementPerSqm;
  double metalPerSqm;
  double interlockPerSqm;

  AppSettings({
    this.tarPerSqm = 1.0,
    this.cementPerSqm = 1.0,
    this.metalPerSqm = 1.0,
    this.interlockPerSqm = 1.0,
  });

  Map<String, dynamic> toMap() => {
    'id': 1,
    'tar_per_sqm': tarPerSqm,
    'cement_per_sqm': cementPerSqm,
    'metal_per_sqm': metalPerSqm,
    'interlock_per_sqm': interlockPerSqm,
  };

  factory AppSettings.fromMap(Map<String, dynamic> m) => AppSettings(
    tarPerSqm: (m['tar_per_sqm'] as num).toDouble(),
    cementPerSqm: (m['cement_per_sqm'] as num).toDouble(),
    metalPerSqm: (m['metal_per_sqm'] as num).toDouble(),
    interlockPerSqm: (m['interlock_per_sqm'] as num).toDouble(),
  );
}