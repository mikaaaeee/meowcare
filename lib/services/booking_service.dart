import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/booking.dart';
import '../utils/format.dart';

/// Creating, reading and updating bookings.
/// The database rules (RLS + triggers) decide who may do what,
/// e.g. only the sitter can accept, only the owner can cancel.
class BookingService {
  BookingService._();

  static SupabaseClient get _client => Supabase.instance.client;

  /// Goes up by one whenever a booking is created or changed,
  /// so lists (like My bookings) know to reload.
  static final changes = ValueNotifier<int>(0);
  static void _notify() => changes.value++;

  static String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('You are not logged in.');
    return user.id;
  }

  /// Sends a booking request. Returns the new booking's id.
  /// Uses the `create_booking` database function, which saves the booking
  /// and its cats together (all or nothing).
  static Future<String> createBooking({
    required String sitterId,
    required DateTime startDate,
    required DateTime endDate,
    required int visitsPerDay,
    required List<String> catIds,
    String? notes,
  }) async {
    final id = await _client.rpc('create_booking', params: {
      'p_sitter_id': sitterId,
      'p_start_date': Format.isoDate(startDate),
      'p_end_date': Format.isoDate(endDate),
      'p_visits_per_day': visitsPerDay,
      'p_notes': notes ?? '',
      'p_cat_ids': catIds,
    });
    _notify();
    return id as String;
  }

  /// All bookings the logged-in pawrent has made.
  static Future<List<Booking>> fetchMyBookingsAsOwner() async {
    final rows = await _client
        .from('bookings')
        .select(Booking.selectQuery)
        .eq('owner_id', _userId)
        .order('start_date');
    return rows.map((row) => Booking.fromMap(row)).toList();
  }

  /// All bookings sent to the logged-in sitter.
  static Future<List<Booking>> fetchMyBookingsAsSitter() async {
    final rows = await _client
        .from('bookings')
        .select(Booking.selectQuery)
        .eq('sitter_id', _userId)
        .order('start_date');
    return rows.map((row) => Booking.fromMap(row)).toList();
  }

  static Future<Booking> fetchBooking(String bookingId) async {
    final row = await _client
        .from('bookings')
        .select(Booking.selectQuery)
        .eq('id', bookingId)
        .single();
    return Booking.fromMap(row);
  }

  static Future<Booking> _setStatus(String bookingId, String status) async {
    final row = await _client
        .from('bookings')
        .update({'status': status})
        .eq('id', bookingId)
        .select(Booking.selectQuery)
        .single();
    _notify();
    return Booking.fromMap(row);
  }

  static Future<Booking> cancel(String bookingId) =>
      _setStatus(bookingId, 'cancelled');

  static Future<Booking> markCompleted(String bookingId) =>
      _setStatus(bookingId, 'completed');

  /// Sitter only (the database blocks anyone else).
  static Future<Booking> accept(String bookingId) =>
      _setStatus(bookingId, 'accepted');

  /// Sitter only (the database blocks anyone else).
  static Future<Booking> decline(String bookingId) =>
      _setStatus(bookingId, 'declined');

  /// The other person's phone number. Returns null when it's not allowed yet
  /// (the database only shares it after the booking is accepted).
  static Future<String?> fetchPhoneOf(String userId) async {
    final row = await _client
        .from('private_contacts')
        .select('phone')
        .eq('user_id', userId)
        .maybeSingle();
    final phone = (row?['phone'] as String?)?.trim();
    return (phone == null || phone.isEmpty) ? null : phone;
  }

  /// Turns a Malaysian number into a WhatsApp link.
  /// "012-345 6789" → https://wa.me/60123456789
  static Uri whatsAppLink(String phone, {String? message}) {
    var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) digits = '6$digits'; // 012… → 6012…
    final query =
        message == null ? '' : '?text=${Uri.encodeComponent(message)}';
    return Uri.parse('https://wa.me/$digits$query');
  }
}
