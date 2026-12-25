import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sitter_listing.dart';

/// Finds approved sitters for pawrents.
class SitterSearchService {
  SitterSearchService._();

  static SupabaseClient get _client => Supabase.instance.client;

  /// [area] null = all areas. [service] null = any service.
  static Future<List<SitterListing>> search({
    String? area,
    String? service,
  }) async {
    // `profiles(full_name, photo_url)` pulls in the sitter's name and photo
    // through the link between sitter_profiles.user_id and profiles.id.
    var query = _client
        .from('sitter_profiles')
        .select('*, profiles(full_name, photo_url)')
        .eq('is_approved', true);

    if (area != null) {
      query = query.eq('area', area);
    }
    if (service != null) {
      // services is a text[] column: keep sitters whose list includes it
      query = query.contains('services', [service]);
    }

    final rows = await query.order('created_at', ascending: false);
    return rows.map((row) => SitterListing.fromMap(row)).toList();
  }
}
