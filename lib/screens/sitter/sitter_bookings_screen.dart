import 'package:material_ui/material_ui.dart';

import '../../models/booking.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../widgets/sitter_booking_card.dart';
import 'sitter_booking_detail_screen.dart';

/// Which bookings a tab shows.
enum SitterBookingsView {
  /// Requests tab: new requests waiting for an answer
  requests,

  /// Schedule tab: accepted visits coming up, plus past bookings
  schedule,
}

/// Used for both sitter tabs (Requests and Schedule). Same data, different
/// filter, so one screen does both instead of two near-copies.
class SitterBookingsScreen extends StatefulWidget {
  const SitterBookingsScreen({super.key, required this.view});

  final SitterBookingsView view;

  @override
  State<SitterBookingsScreen> createState() => _SitterBookingsScreenState();
}

class _SitterBookingsScreenState extends State<SitterBookingsScreen> {
  late Future<List<Booking>> _future = BookingService.fetchMyBookingsAsSitter();

  @override
  void initState() {
    super.initState();
    // When a booking changes (e.g. accepted in the detail screen),
    // both tabs reload, so it moves from Requests to Schedule.
    BookingService.changes.addListener(_reload);
  }

  @override
  void dispose() {
    BookingService.changes.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final future = BookingService.fetchMyBookingsAsSitter();
    setState(() => _future = future);
    await future;
  }

  void _open(Booking booking) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SitterBookingDetailScreen(booking: booking),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRequests = widget.view == SitterBookingsView.requests;

    return Scaffold(
      appBar: AppBar(
        title: Text(isRequests ? 'Booking requests' : 'My schedule'),
      ),
      body: FutureBuilder<List<Booking>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AuthService.friendlyError(snapshot.error!)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _reload,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }

          final all = snapshot.data ?? [];

          if (isRequests) {
            final pending = all.where((b) => b.isPending && b.isUpcoming).toList();
            return _List(
              sections: [_Section(null, pending)],
              emptyIcon: Icons.inbox,
              emptyText: 'No new requests right now.\n'
                  'Make sure your profile is complete and approved.',
              onRefresh: _reload,
              onTap: _open,
            );
          }

          final upcoming =
              all.where((b) => b.isAccepted && b.isUpcoming).toList();
          final past = all.where((b) => !b.isUpcoming).toList()
            ..sort((a, b) => b.startDate.compareTo(a.startDate));

          return _List(
            sections: [
              _Section('Coming up', upcoming),
              _Section('History', past),
            ],
            emptyIcon: Icons.calendar_month,
            emptyText: 'Accepted bookings will show up here.',
            onRefresh: _reload,
            onTap: _open,
          );
        },
      ),
    );
  }
}

class _Section {
  const _Section(this.title, this.bookings);
  final String? title;
  final List<Booking> bookings;
}

class _List extends StatelessWidget {
  const _List({
    required this.sections,
    required this.emptyIcon,
    required this.emptyText,
    required this.onRefresh,
    required this.onTap,
  });

  final List<_Section> sections;
  final IconData emptyIcon;
  final String emptyText;
  final Future<void> Function() onRefresh;
  final void Function(Booking) onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final nonEmpty = sections.where((s) => s.bookings.isNotEmpty).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: nonEmpty.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 120),
                Icon(emptyIcon, size: 56, color: colors.primary),
                const SizedBox(height: 12),
                Text(
                  emptyText,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final section in nonEmpty) ...[
                  if (section.title != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                      child: Text(
                        section.title!,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  for (final booking in section.bookings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SitterBookingCard(
                        booking: booking,
                        onTap: () => onTap(booking),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
