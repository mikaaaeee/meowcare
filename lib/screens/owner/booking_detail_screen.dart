import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/booking.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../utils/format.dart';
import '../../widgets/booking_status_chip.dart';

/// Screen 7 in the wireframe: one booking, seen by the pawrent.
class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  late Booking _booking = widget.booking;
  bool _busy = false;
  String? _sitterPhone;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// Get the latest status (the sitter may have accepted since we opened it)
  /// and, if accepted, the sitter's WhatsApp number.
  Future<void> _refresh() async {
    try {
      final latest = await BookingService.fetchBooking(_booking.id);
      String? phone;
      if (latest.isAccepted || latest.status == 'completed') {
        phone = await BookingService.fetchPhoneOf(latest.sitterId);
      }
      if (!mounted) return;
      setState(() {
        _booking = latest;
        _sitterPhone = phone;
      });
    } catch (_) {
      // Keep showing what we have; pull to refresh can try again.
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _run(Future<Booking> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() => _booking = updated);
      _showMessage(done);
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    final ok = await _confirm(
      'Cancel this booking?',
      'The sitter will see that you cancelled.',
      'Cancel booking',
    );
    if (ok) await _run(() => BookingService.cancel(_booking.id), 'Booking cancelled');
  }

  Future<void> _complete() async {
    final ok = await _confirm(
      'Mark as completed?',
      'Do this after the visits are done.',
      'Mark completed',
    );
    if (ok) {
      await _run(
        () => BookingService.markCompleted(_booking.id),
        'Marked as completed. Thanks for using MeowCare!',
      );
    }
  }

  Future<void> _openWhatsApp() async {
    final phone = _sitterPhone;
    if (phone == null) return;
    final link = BookingService.whatsAppLink(
      phone,
      message: 'Hi ${_booking.sitterName}! This is about my MeowCare booking '
          'for ${Format.dateRange(_booking.startDate, _booking.endDate)}.',
    );
    final opened = await launchUrl(link, mode: LaunchMode.externalApplication);
    if (!opened) _showMessage('Could not open WhatsApp. Number: $phone');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final b = _booking;

    return Scaffold(
      appBar: AppBar(title: const Text('Booking detail')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _StatusBanner(booking: b),
            const SizedBox(height: 16),
            _Timeline(status: b.status),
            const SizedBox(height: 20),

            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  children: [
                    _Row('Sitter', b.sitterName),
                    _Row('Dates', Format.dateRange(b.startDate, b.endDate)),
                    _Row(
                      'Visits',
                      '${b.visitsPerDay} per day · ${b.totalVisits} in total',
                    ),
                    _Row('Cats', b.catNames),
                    _Row(
                      'Estimated total',
                      b.estimatedTotal == null
                          ? '—'
                          : '${Format.money(b.estimatedTotal!)} (pay sitter directly)',
                      last: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (b.notes != null) ...[
              Text(
                'Your notes',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 6),
              Text(b.notes!, style: const TextStyle(height: 1.45)),
              const SizedBox(height: 20),
            ],

            // WhatsApp: only after the sitter accepts
            if (_sitterPhone != null)
              FilledButton.icon(
                onPressed: _openWhatsApp,
                icon: const Icon(Icons.chat),
                label: Text('WhatsApp ${b.sitterName}'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF15803D),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
              )
            else if (b.isPending)
              Text(
                'You\'ll get the sitter\'s WhatsApp number once they accept.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
          ],
        ),
      ),
      bottomNavigationBar: (b.isPending || b.isAccepted)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _cancel,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        child: const Text('Cancel booking'),
                      ),
                    ),
                    if (b.isAccepted) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          // Only once the visits have started
                          onPressed: (_busy || !b.canComplete) ? null : _complete,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          child: const Text('Mark completed'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = BookingStatusChip.styleFor(booking.status);
    final message = switch (booking.status) {
      'pending' => 'Waiting for ${booking.sitterName} to reply.',
      'accepted' => '${booking.sitterName} accepted your request! '
          'WhatsApp them to share your address and key details.',
      'declined' => '${booking.sitterName} can\'t take this booking. '
          'Try another sitter in the Find tab.',
      'cancelled' => 'You cancelled this booking.',
      'completed' => 'All done. We hope your cat had a lovely time!',
      _ => '',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
          const SizedBox(height: 4),
          Text(message, style: TextStyle(color: fg)),
        ],
      ),
    );
  }
}

/// Pending → Accepted → Completed, with the reached steps filled in.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Declined / cancelled bookings stop after "Pending"
    final reached = switch (status) {
      'accepted' => 2,
      'completed' => 3,
      _ => 1,
    };
    const steps = ['Pending', 'Accepted', 'Completed'];

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: i < reached
                    ? colors.primary
                    : Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                steps[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: i < reached ? colors.onPrimary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: last
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.outlineVariant)),
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
