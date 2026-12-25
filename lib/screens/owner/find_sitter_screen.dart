import 'package:material_ui/material_ui.dart';

import '../../config/app_constants.dart';
import '../../models/sitter_listing.dart';
import '../../services/auth_service.dart';
import '../../services/sitter_search_service.dart';
import 'sitter_detail_screen.dart';

/// Owner's "Find" tab: approved sitters, filtered by area and service.
class FindSitterScreen extends StatefulWidget {
  const FindSitterScreen({super.key});

  @override
  State<FindSitterScreen> createState() => _FindSitterScreenState();
}

class _FindSitterScreenState extends State<FindSitterScreen> {
  String? _area; // null = all areas
  String? _service; // null = any service
  late Future<List<SitterListing>> _resultsFuture = _search();

  Future<List<SitterListing>> _search() =>
      SitterSearchService.search(area: _area, service: _service);

  Future<void> _refresh() async {
    final future = _search();
    setState(() => _resultsFuture = future);
    await future;
  }

  void _setArea(String? area) {
    _area = area;
    _refresh();
  }

  void _setService(String? service) {
    _service = service;
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Find a cat sitter')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Filters ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: DropdownButtonFormField<String?>(
              // The key makes the dropdown reset when "Clear filters" is used.
              key: ValueKey(_area),
              initialValue: _area,
              decoration: const InputDecoration(
                labelText: 'Area',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All areas'),
                ),
                for (final area in AppConstants.areas)
                  DropdownMenuItem<String?>(value: area, child: Text(area)),
              ],
              onChanged: _setArea,
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Any service'),
                    selected: _service == null,
                    onSelected: (_) => _setService(null),
                  ),
                ),
                for (final service in AppConstants.services)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(service),
                      selected: _service == service,
                      onSelected: (on) => _setService(on ? service : null),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),

          // ── Results ──────────────────────────────────────────────
          Expanded(
            child: FutureBuilder<List<SitterListing>>(
              future: _resultsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _Message(
                    icon: Icons.cloud_off,
                    text: AuthService.friendlyError(snapshot.error!),
                    action: FilledButton(
                      onPressed: _refresh,
                      child: const Text('Try again'),
                    ),
                  );
                }

                final sitters = snapshot.data ?? [];
                if (sitters.isEmpty) {
                  final filtered = _area != null || _service != null;
                  return _Message(
                    icon: Icons.search_off,
                    text: filtered
                        ? 'No sitters match these filters yet. '
                            'Try another area or service.'
                        : 'No sitters available yet. Check back soon!',
                    action: filtered
                        ? TextButton(
                            onPressed: () {
                              _area = null;
                              _service = null;
                              _refresh();
                            },
                            child: const Text('Clear filters'),
                          )
                        : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: sitters.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return Text(
                          '${sitters.length} sitter${sitters.length == 1 ? '' : 's'} found',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        );
                      }
                      final sitter = sitters[i - 1];
                      return _SitterCard(
                        sitter: sitter,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SitterDetailScreen(sitter: sitter),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SitterCard extends StatelessWidget {
  const _SitterCard({required this.sitter, required this.onTap});

  final SitterListing sitter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final profile = sitter.profile;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SitterAvatar(name: sitter.name, photoUrl: sitter.photoUrl),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sitter.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.area ?? '',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    if (profile.experienceLabel != null)
                      Text(
                        profile.experienceLabel!,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      profile.priceLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sitter's photo, or the first letter of their name.
class SitterAvatar extends StatelessWidget {
  const SitterAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 32,
  });

  final String name;
  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final url = photoUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      backgroundImage: url == null ? null : NetworkImage(url),
      onBackgroundImageError: url == null ? null : (_, _) {},
      child: url == null
          ? Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: TextStyle(
                fontSize: radius * 0.75,
                color: colors.onPrimaryContainer,
              ),
            )
          : null,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
