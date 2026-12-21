/// One cat profile, matching the `cats` table in Supabase.
class Cat {
  const Cat({
    required this.id,
    required this.ownerId,
    required this.name,
    this.photoUrl,
    this.birthDate,
    this.breed,
    this.diet,
    this.habits,
    this.healthNotes,
    this.vetName,
    this.vetPhone,
  });

  final String id;
  final String ownerId;
  final String name;
  final String? photoUrl;
  final DateTime? birthDate;
  final String? breed;
  final String? diet;
  final String? habits;
  final String? healthNotes;
  final String? vetName;
  final String? vetPhone;

  /// Builds a Cat from one row returned by Supabase.
  factory Cat.fromMap(Map<String, dynamic> map) {
    final birth = map['birth_date'] as String?;
    return Cat(
      id: map['id'] as String,
      ownerId: map['owner_id'] as String,
      name: map['name'] as String,
      photoUrl: map['photo_url'] as String?,
      birthDate: birth == null ? null : DateTime.parse(birth),
      breed: map['breed'] as String?,
      diet: map['diet'] as String?,
      habits: map['habits'] as String?,
      healthNotes: map['health_notes'] as String?,
      vetName: map['vet_name'] as String?,
      vetPhone: map['vet_phone'] as String?,
    );
  }

  /// Short age label, e.g. "2 yrs", "5 mths", or null if no birth date.
  String? get ageLabel {
    final birth = birthDate;
    if (birth == null) return null;
    final now = DateTime.now();
    var months = (now.year - birth.year) * 12 + (now.month - birth.month);
    if (now.day < birth.day) months--;
    if (months < 1) return 'Under 1 mth';
    if (months < 12) return '$months mth${months == 1 ? '' : 's'}';
    final years = months ~/ 12;
    return '$years yr${years == 1 ? '' : 's'}';
  }
}

/// The editable fields of a cat, used when adding or updating.
class CatInput {
  const CatInput({
    required this.name,
    this.birthDate,
    this.breed,
    this.diet,
    this.habits,
    this.healthNotes,
    this.vetName,
    this.vetPhone,
  });

  final String name;
  final DateTime? birthDate;
  final String? breed;
  final String? diet;
  final String? habits;
  final String? healthNotes;
  final String? vetName;
  final String? vetPhone;

  /// Turns empty text into null so the database stays clean.
  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  Map<String, dynamic> toMap() {
    final birth = birthDate;
    return {
      'name': name.trim(),
      'birth_date': birth == null
          ? null
          : '${birth.year.toString().padLeft(4, '0')}-'
              '${birth.month.toString().padLeft(2, '0')}-'
              '${birth.day.toString().padLeft(2, '0')}',
      'breed': _clean(breed),
      'diet': _clean(diet),
      'habits': _clean(habits),
      'health_notes': _clean(healthNotes),
      'vet_name': _clean(vetName),
      'vet_phone': _clean(vetPhone),
    };
  }
}
