import 'package:material_ui/material_ui.dart';

import '../../config/app_constants.dart';
import '../../models/cat.dart';
import '../../models/sitter_listing.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/cat_service.dart';
import '../../utils/format.dart';
import '../../widgets/cat_avatar.dart';
import 'cat_form_screen.dart';

/// Screen 5 in the wireframe: the pawrent asks a sitter for home visits.
class BookingRequestScreen extends StatefulWidget {
  const BookingRequestScreen({super.key, required this.sitter});

  final SitterListing sitter;

  @override
  State<BookingRequestScreen> createState() => _BookingRequestScreenState();
}

class _BookingRequestScreenState extends State<BookingRequestScreen> {
  late Future<List<Cat>> _catsFuture = CatService.fetchMyCats();
  final _notes = TextEditingController();
  final Set<String> _selectedCatIds = {};
  DateTimeRange? _dates;
  int _visitsPerDay = 1;
  bool _sending = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  double? get _price => widget.sitter.profile.pricePerVisit;

  int get _days =>
      _dates == null ? 0 : _dates!.end.difference(_dates!.start).inDays + 1;

  /// Days in the chosen range that the sitter didn't mark as available.
  List<DateTime> get _unavailableDays {
    final range = _dates;
    if (range == null) return [];
    final available = widget.sitter.profile.availableDays;
    return [
      for (var i = 0; i < _days; i++)
        if (!available.contains(
          Format.weekdayKey(range.start.add(Duration(days: i))),
        ))
          range.start.add(Duration(days: i)),
    ];
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
      initialDateRange: _dates,
      helpText: 'When do you need visits?',
      saveText: 'Done',
    );
    if (picked != null) setState(() => _dates = picked);
  }

  Future<void> _addCat() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CatFormScreen()),
    );
    if (mounted) setState(() => _catsFuture = CatService.fetchMyCats());
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _send() async {
    final range = _dates;
    if (range == null) {
      _showMessage('Please choose your dates.');
      return;
    }
    if (_selectedCatIds.isEmpty) {
      _showMessage('Please choose at least one cat.');
      return;
    }

    setState(() => _sending = true);
    try {
      await BookingService.createBooking(
        sitterId: widget.sitter.profile.userId,
        startDate: range.start,
        endDate: range.end,
        visitsPerDay: _visitsPerDay,
        catIds: _selectedCatIds.toList(),
        notes: _notes.text,
      );
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.mark_email_read_outlined, size: 40),
          title: const Text('Request sent!'),
          content: Text(
            '${widget.sitter.name} will accept or decline your request. '
            'You can follow it in the Bookings tab.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      // Back to the main screen (the Find tab)
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _section(String title, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final sitter = widget.sitter;
    final availableLabel = sitter.profile.availableDays
        .map((d) => AppConstants.days[d] ?? d)
        .join(', ');

    return Scaffold(
      appBar: AppBar(title: const Text('Request booking')),
      body: FutureBuilder<List<Cat>>(
        future: _catsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final cats = snapshot.data ?? [];

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Who you're booking
              Card(
                margin: const EdgeInsets.only(bottom: 20),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    backgroundImage: sitter.photoUrl == null
                        ? null
                        : NetworkImage(sitter.photoUrl!),
                    child: sitter.photoUrl == null
                        ? Text(sitter.name[0].toUpperCase())
                        : null,
                  ),
                  title: Text(
                    sitter.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Home visit · ${sitter.profile.priceLabel}'),
                ),
              ),

              _section(
                'Dates',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickDates,
                      icon: const Icon(Icons.date_range),
                      label: Text(
                        _dates == null
                            ? 'Choose dates'
                            : '${Format.dateRange(_dates!.start, _dates!.end)}'
                                '  ($_days day${_days == 1 ? '' : 's'})',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Usually available: ${availableLabel.isEmpty ? '—' : availableLabel}',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (_unavailableDays.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Heads up: ${sitter.name} isn\'t usually available on '
                          '${_unavailableDays.map(Format.shortDate).join(', ')}. '
                          'You can still send the request.',
                          style: const TextStyle(color: Color(0xFF92400E)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              _section(
                'Visits per day',
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('1')),
                    ButtonSegment(value: 2, label: Text('2')),
                    ButtonSegment(value: 3, label: Text('3')),
                  ],
                  selected: {_visitsPerDay},
                  onSelectionChanged: (s) =>
                      setState(() => _visitsPerDay = s.first),
                ),
              ),

              _section(
                'Which cats?',
                cats.isEmpty
                    ? Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              const Text(
                                'You haven\'t added any cats yet. '
                                'Add one so the sitter knows how to care for them.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                onPressed: _addCat,
                                icon: const Icon(Icons.add),
                                label: const Text('Add a cat'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Card(
                        margin: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final cat in cats)
                              CheckboxListTile(
                                value: _selectedCatIds.contains(cat.id),
                                onChanged: (on) => setState(() {
                                  on == true
                                      ? _selectedCatIds.add(cat.id)
                                      : _selectedCatIds.remove(cat.id);
                                }),
                                secondary: CatAvatar(
                                  photoUrl: cat.photoUrl,
                                  radius: 20,
                                ),
                                title: Text(cat.name),
                                subtitle: cat.healthNotes == null
                                    ? null
                                    : const Text('Has health notes'),
                              ),
                          ],
                        ),
                      ),
              ),

              _section(
                'Notes for the sitter',
                TextField(
                  controller: _notes,
                  maxLines: 4,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText:
                        'e.g. Key is with the guard. Feed at 8am and 7pm. '
                        'Mochi hides under the bed.',
                  ),
                ),
              ),

              // Price summary
              if (_dates != null && _price != null)
                Card(
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_days day${_days == 1 ? '' : 's'} × '
                          '$_visitsPerDay visit${_visitsPerDay == 1 ? '' : 's'} × '
                          '${Format.money(_price!)}',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Estimated total: '
                          '${Format.money(_price! * _days * _visitsPerDay)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You pay the sitter directly (cash or DuitNow).',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: _sending ? null : _send,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _sending
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Send request'),
          ),
        ),
      ),
    );
  }
}
