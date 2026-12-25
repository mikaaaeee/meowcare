import 'package:material_ui/material_ui.dart';

import '../../models/booking.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../utils/format.dart';
import '../../widgets/booking_status_chip.dart';
import 'booking_detail_screen.dart';

/// Screen 6 in the wireframe: the pawrent's bookings, Upcoming and Past.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  late Future<List<Booking>> _future = BookingService.fetchMyBookingsAsOwner();

  @override
  void initState() {
    super.initState();
    // Reload whenever a booking is created, cancelled or completed anywhere
    BookingService.changes.addListener(_reload);
  }

  @override
  void dispose() {
    BookingService.changes.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final future = BookingService.fetchMyBookingsAsOwner();
    setState(() => _future = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My bookings'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Upcoming'), Tab(text: 'Past')],
          ),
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
            final upcoming = all.where((b) => b.isUpcoming).toList();
            // Past: newest first
            final past = all.where((b) => !b.isUpcoming).toList()
              ..sort((a, b) => b.startDate.compareTo(a.startDate));

            return TabBarView(
              children: [
                _BookingList(
                  bookings: upcoming,
                  emptyText:
                      'No upcoming bookings.\nFind a sitter in the Find tab!',
                  onRefresh: _reload,
                ),
                _BookingList(
                  bookings: past,
                  emptyText: 'Past bookings will show up here.',
                  onRefresh: _reload,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BookingList extends StatelessWidget {
  const _BookingList({
    required this.bookings,
    required this.emptyText,
    required this.onRefresh,
  });

  final List<Booking> bookings;
  final String emptyText;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: bookings.isEmpty
          // ListView so pull-to-refresh still works when empty
          ? ListView(
              children: [
                const SizedBox(height: 120),
                Icon(Icons.event_note, size: 56, color: colors.primary),
                const SizedBox(height: 12),
                Text(
                  emptyText,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: bookings.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final booking = bookings[i];
                return Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BookingDetailScreen(booking: booking),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  booking.sitterName,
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
                            booking.catNames,
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
