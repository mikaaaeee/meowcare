/// A sitter's public profile, matching the `sitter_profiles` table.
class SitterProfile {
  const SitterProfile({
    required this.userId,
    this.bio,
    this.experienceYears,
    this.area,
    this.services = const [],
    this.pricePerVisit,
    this.availableDays = const [],
    this.isApproved = false,
  });

  final String userId;
  final String? bio;
  final int? experienceYears;
  final String? area;
  final List<String> services;
  final double? pricePerVisit;
  final List<String> availableDays; // e.g. ['mon', 'tue']
  final bool isApproved;

  factory SitterProfile.fromMap(Map<String, dynamic> map) {
    final price = map['price_per_visit'];
    return SitterProfile(
      userId: map['user_id'] as String,
      bio: map['bio'] as String?,
      experienceYears: map['experience_years'] as int?,
      area: map['area'] as String?,
      services: List<String>.from(map['services'] as List? ?? const []),
      // numeric columns can arrive as int, double or String, so handle all
      pricePerVisit: price == null ? null : double.tryParse(price.toString()),
      availableDays:
          List<String>.from(map['available_days'] as List? ?? const []),
      isApproved: map['is_approved'] as bool? ?? false,
    );
  }

  /// Fields the sitter can edit. is_approved is NOT here:
  /// only the admin can change it (the database enforces this too).
  Map<String, dynamic> toEditableMap() => {
        'user_id': userId,
        'bio': bio,
        'experience_years': experienceYears,
        'area': area,
        'services': services,
        'price_per_visit': pricePerVisit,
        'available_days': availableDays,
      };

  /// e.g. "RM 30 / visit" or "RM 32.50 / visit"
  String get priceLabel {
    final price = pricePerVisit;
    if (price == null) return 'Price not set';
    final text = price == price.roundToDouble()
        ? price.toStringAsFixed(0)
        : price.toStringAsFixed(2);
    return 'RM $text / visit';
  }

  /// e.g. "3 years with cats", or null if not filled in
  String? get experienceLabel {
    final years = experienceYears;
    if (years == null) return null;
    return '$years year${years == 1 ? '' : 's'} with cats';
  }

  /// True when the important fields are filled in.
  bool get isComplete =>
      (bio?.isNotEmpty ?? false) &&
      area != null &&
      pricePerVisit != null &&
      services.isNotEmpty &&
      availableDays.isNotEmpty;
}
