import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/booking.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/cat_service.dart';
import '../../utils/format.dart';
import '../../widgets/booking_status_chip.dart';
import '../../widgets/cat_avatar.dart';
import '../owner/cat_detail_screen.dart';

/// One booking, seen by the SITTER: accept/decline, see the cats' care info.
class SitterBookingDetailScreen extends StatefulWidget {
  const SitterBookingDetailScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<SitterBookingDetailScreen> createState() =>
      _SitterBookingDetailScreenState();
}

class _SitterBookingDetailScreenState extends State<SitterBookingDetailScreen> {
  late Booking _booking = widget.booking;
  bool _busy = false;
  String? _ownerPhone;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final latest = await BookingService.fetchBooking(_booking.id);
      String? phone;
      // The database only shares the owner's number once accepted.
      if (latest.isAccepted || latest.status == 'completed') {
        phone = await BookingService.fetchPhoneOf(latest.ownerId);
      }
      if (!mounted) return;
      setState(() {
        _booking = latest;
        _ownerPhone = phone;
      });
    } catch (_) {
      // Keep what we have; pull down to try again.
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      final updated = await BookingService.accept(_booking.id);
      if (!mounted) return;
      setState(() => _booking = updated);
      _showMessage('Booking accepted! The pawrent can now WhatsApp you.');
      _refresh();
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decline() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Decline this request?'),
        content: Text(
          '${_booking.ownerName} will see that you can\'t take this booking.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Decline'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      final updated = await BookingService.decline(_booking.id);
      if (!mounted) return;
      setState(() => _booking = updated);
      _showMessage('Request declined.');
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens the full cat profile (read-only) so the sitter knows how to care.
  Future<void> _openCat(BookingCat bookingCat) async {
    try {
      final cat = await CatService.fetchCat(bookingCat.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CatDetailScreen(cat: cat, canEdit: false),
        ),
      );
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
    }
  }

  Future<void> _openWhatsApp() async {
    final phone = _ownerPhone;
    if (phone == null) return;
    final link = BookingService.whatsAppLink(
      phone,
      message: 'Hi ${_booking.ownerName}! I\'m your MeowCare sitter for '
          '${Format.dateRange(_booking.startDate, _booking.endDate)}.',
    );
    final opened = await launchUrl(link, mode: LaunchMode.externalApplication);
    if (!opened) _showMessage('Could not open WhatsApp. Number: $phone');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final b = _booking;
    final (label, bg, fg) = BookingStatusChip.styleFor(b.status);

    final message = switch (b.status) {
      'pending' => 'New request from ${b.ownerName}. Check the cats\' needs, '
          'then accept or decline.',
      'accepted' => 'You accepted this booking. The pawrent will WhatsApp you '
          'with their address and key details.',
      'declined' => 'You declined this request.',
      'cancelled' => '${b.ownerName} cancelled this booking.',
      'completed' => 'Completed. Thank you for caring for these cats!',
      _ => '',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Booking request')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Status
            Container(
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
            ),
            const SizedBox(height: 20),

            // Details
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Line(Icons.person_outline, 'Pawrent', b.ownerName),
                    _Line(
                      Icons.date_range,
                      'Dates',
                      '${Format.date(b.startDate)} → ${Format.date(b.endDate)}',
                    ),
                    _Line(
                      Icons.repeat,
                      'Visits',
                      '${b.visitsPerDay} per day · ${b.totalVisits} in total',
                    ),
                    _Line(
                      Icons.payments_outlined,
                      'You earn (estimate)',
                      b.estimatedTotal == null
                          ? '—'
                          : '${Format.money(b.estimatedTotal!)} · paid to you directly',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Cats
            Text(
              'Cats to care for',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap a cat to see its diet, habits and health notes.',
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final cat in b.cats)
                    ListTile(
                      leading: CatAvatar(photoUrl: cat.photoUrl, radius: 22),
                      title: Text(
                        cat.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openCat(cat),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (b.notes != null) ...[
              Text(
                'Notes from ${b.ownerName}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 6),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(b.notes!, style: const TextStyle(height: 1.45)),
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (_ownerPhone != null)
              FilledButton.icon(
                onPressed: _openWhatsApp,
                icon: const Icon(Icons.chat),
                label: Text('WhatsApp ${b.ownerName}'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF15803D),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
          ],
        ),
      ),
      // Accept / Decline only while the request is pending
      bottomNavigationBar: b.isPending
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _decline,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy ? null : _accept,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
                ),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
