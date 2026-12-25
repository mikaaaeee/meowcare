import 'package:material_ui/material_ui.dart';

import '../models/booking.dart';
import '../utils/format.dart';
import 'booking_status_chip.dart';

/// A booking in the sitter's lists: pawrent, dates, cats, earnings.
class SitterBookingCard extends StatelessWidget {
  const SitterBookingCard({
    super.key,
    required this.booking,
    required this.onTap,
  });

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final total = booking.estimatedTotal;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.ownerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  BookingStatusChip(status: booking.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${Format.dateRange(booking.startDate, booking.endDate)}'
                ' · ${booking.visitsPerDay} visit'
                '${booking.visitsPerDay == 1 ? '' : 's'}/day',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(
                '🐱 ${booking.catNames}',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              if (total != null) ...[
                const SizedBox(height: 6),
                Text(
                  Format.money(total),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
