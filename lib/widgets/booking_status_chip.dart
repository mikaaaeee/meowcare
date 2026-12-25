import 'package:material_ui/material_ui.dart';

/// Coloured label for a booking status. Colours differ in lightness,
/// and the text always says the status, so it doesn't rely on colour alone.
class BookingStatusChip extends StatelessWidget {
  const BookingStatusChip({super.key, required this.status});

  final String status;

  static (String, Color, Color) styleFor(String status) => switch (status) {
        'pending' => ('Pending', const Color(0xFFFEF3C7), const Color(0xFF92400E)),
        'accepted' => ('Accepted', const Color(0xFFDCFCE7), const Color(0xFF166534)),
        'completed' => ('Completed', const Color(0xFFDBEAFE), const Color(0xFF1E40AF)),
        'declined' => ('Declined', const Color(0xFFF3F4F6), const Color(0xFF374151)),
        'cancelled' => ('Cancelled', const Color(0xFFF3F4F6), const Color(0xFF374151)),
        _ => (status, const Color(0xFFF3F4F6), const Color(0xFF374151)),
      };

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = styleFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
