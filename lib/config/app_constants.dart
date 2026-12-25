/// Fixed lists used across the app. Change them here, in one place.
class AppConstants {
  AppConstants._();

  /// Areas a sitter can cover (v1 launch area: Shah Alam and nearby).
  static const areas = <String>[
    'Shah Alam – Seksyen 1–12',
    'Shah Alam – Seksyen 13–24',
    'Shah Alam – Seksyen 25–36',
    'Setia Alam',
    'Bukit Jelutong',
    'Kota Kemuning',
    'Klang',
    'Subang Jaya',
  ];

  /// What a sitter can do during a home visit.
  static const services = <String>[
    'Feeding',
    'Litter cleaning',
    'Playtime',
    'Give medication',
    'Brushing / grooming',
  ];

  /// Stored in the database as these short keys, shown with the labels.
  static const days = <String, String>{
    'mon': 'Mon',
    'tue': 'Tue',
    'wed': 'Wed',
    'thu': 'Thu',
    'fri': 'Fri',
    'sat': 'Sat',
    'sun': 'Sun',
  };
}
