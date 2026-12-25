/// One booking, with the sitter's name/photo and the cats it covers.
class Booking {
  const Booking({
    required this.id,
    required this.ownerId,
    required this.sitterId,
    required this.startDate,
    required this.endDate,
    required this.visitsPerDay,
    required this.status,
    this.notes,
    this.pricePerVisit,
    this.sitterName = 'Cat sitter',
    this.sitterPhotoUrl,
    this.ownerName = 'Pawrent',
    this.cats = const [],
  });

  final String id;
  final String ownerId;
  final String sitterId;
  final DateTime startDate;
  final DateTime endDate;
  final int visitsPerDay;
  final String status; // pending, accepted, declined, cancelled, completed
  final String? notes;
  final double? pricePerVisit;
  final String sitterName;
  final String? sitterPhotoUrl;
  final String ownerName;
  final List<BookingCat> cats;

  /// The columns to ask Supabase for, including linked sitter, owner and cats.
  /// `bookings` links to `profiles` twice (owner and sitter), so we name
  /// which link to follow with `!<constraint name>`.
  static const selectQuery = '*, '
      'sitter:profiles!bookings_sitter_id_fkey(full_name, photo_url), '
      'owner:profiles!bookings_owner_id_fkey(full_name), '
      'booking_cats(cats(id, name, photo_url))';

  factory Booking.fromMap(Map<String, dynamic> map) {
    final sitter = map['sitter'] as Map<String, dynamic>?;
    final owner = map['owner'] as Map<String, dynamic>?;
    final links = (map['booking_cats'] as List?) ?? const [];
    final price = map['price_per_visit'];

    String nameOr(Map<String, dynamic>? person, String fallback) {
      final name = (person?['full_name'] as String?)?.trim();
      return (name == null || name.isEmpty) ? fallback : name;
    }

    return Booking(
      id: map['id'] as String,
      ownerId: map['owner_id'] as String,
      sitterId: map['sitter_id'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: DateTime.parse(map['end_date'] as String),
      visitsPerDay: map['visits_per_day'] as int? ?? 1,
      status: map['status'] as String,
      notes: map['notes'] as String?,
      pricePerVisit: price == null ? null : double.tryParse(price.toString()),
      sitterName: nameOr(sitter, 'Cat sitter'),
      sitterPhotoUrl: sitter?['photo_url'] as String?,
      ownerName: nameOr(owner, 'Pawrent'),
      cats: [
        for (final link in links)
          if ((link as Map<String, dynamic>)['cats'] != null)
            BookingCat.fromMap(link['cats'] as Map<String, dynamic>),
      ],
    );
  }

  int get days => endDate.difference(startDate).inDays + 1;
  int get totalVisits => days * visitsPerDay;

  double? get estimatedTotal =>
      pricePerVisit == null ? null : pricePerVisit! * totalVisits;

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';

  /// Still coming up (or happening now) and not finished or cancelled.
  bool get isUpcoming {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return (isPending || isAccepted) && !endDate.isBefore(todayDate);
  }

  /// The owner can mark it done once the visits have started.
  bool get canComplete {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return isAccepted && !startDate.isAfter(todayDate);
  }

  String get catNames =>
      cats.isEmpty ? 'No cats' : cats.map((c) => c.name).join(', ');
}

class BookingCat {
  const BookingCat({required this.id, required this.name, this.photoUrl});

  final String id;
  final String name;
  final String? photoUrl;

  factory BookingCat.fromMap(Map<String, dynamic> map) => BookingCat(
        id: map['id'] as String,
        name: map['name'] as String,
        photoUrl: map['photo_url'] as String?,
      );
}
