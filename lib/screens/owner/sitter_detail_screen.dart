import 'package:material_ui/material_ui.dart';

import '../../config/app_constants.dart';
import '../../models/sitter_listing.dart';
import 'booking_request_screen.dart';
import 'find_sitter_screen.dart' show SitterAvatar;

/// Screen 4 in the wireframe: a sitter's public profile, seen by pawrents.
class SitterDetailScreen extends StatelessWidget {
  const SitterDetailScreen({super.key, required this.sitter});

  final SitterListing sitter;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final profile = sitter.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Sitter profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              SitterAvatar(
                name: sitter.name,
                photoUrl: sitter.photoUrl,
                radius: 44,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sitter.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    if (profile.area != null)
                      Text(
                        profile.area!,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified, size: 14, color: Color(0xFF166534)),
                          SizedBox(width: 4),
                          Text(
                            'Approved by MeowCare',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _StatBox(label: 'Price', value: profile.priceLabel),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Experience',
                  value: profile.experienceYears == null
                      ? '—'
                      : '${profile.experienceYears} yr${profile.experienceYears == 1 ? '' : 's'}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          _Heading('About'),
          Text(
            profile.bio ?? '—',
            style: const TextStyle(fontSize: 15, height: 1.45),
          ),
          const SizedBox(height: 20),

          _Heading('Services during a home visit'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final service in profile.services)
                Chip(label: Text(service)),
            ],
          ),
          const SizedBox(height: 20),

          _Heading('Available days'),
          Row(
            children: [
              for (final entry in AppConstants.days.entries)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: profile.availableDays.contains(entry.key)
                          ? colors.primary
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      entry.value.substring(0, 1),
                      textAlign: TextAlign.center,
                      semanticsLabel:
                          '${entry.value}: ${profile.availableDays.contains(entry.key) ? 'available' : 'not available'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: profile.availableDays.contains(entry.key)
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Reviews coming soon.',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BookingRequestScreen(sitter: sitter),
              ),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Request booking'),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      );
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
