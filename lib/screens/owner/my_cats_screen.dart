import 'package:material_ui/material_ui.dart';

import '../../models/cat.dart';
import '../../services/auth_service.dart';
import '../../services/cat_service.dart';
import 'cat_detail_screen.dart';
import 'cat_form_screen.dart';

class MyCatsScreen extends StatefulWidget {
  const MyCatsScreen({super.key});

  @override
  State<MyCatsScreen> createState() => _MyCatsScreenState();
}

class _MyCatsScreenState extends State<MyCatsScreen> {
  late Future<List<Cat>> _catsFuture = CatService.fetchMyCats();

  Future<void> _reload() async {
    final future = CatService.fetchMyCats();
    setState(() => _catsFuture = future);
    await future;
  }

  /// Add a new cat. After saving, show its profile page straight away.
  Future<void> _addCat() async {
    final result = await Navigator.of(context).push<CatFormResult>(
      MaterialPageRoute(builder: (_) => const CatFormScreen()),
    );
    final newCat = result?.cat;
    if (!mounted || newCat == null) return;

    _reload();
    await _openProfile(newCat);
  }

  /// Show one cat's profile. Reload the list when we come back,
  /// in case it was edited or deleted.
  Future<void> _openProfile(Cat cat) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => CatDetailScreen(cat: cat)),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My cats'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _addCat,
              icon: const Icon(Icons.add),
              label: const Text('Add cat'),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Cat>>(
        future: _catsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _MessageView(
              icon: Icons.cloud_off,
              message: AuthService.friendlyError(snapshot.error!),
              buttonLabel: 'Try again',
              onPressed: _reload,
            );
          }

          final cats = snapshot.data ?? [];
          if (cats.isEmpty) {
            return _MessageView(
              icon: Icons.pets,
              message:
                  'Add your first cat so sitters know how to care for them.',
              buttonLabel: 'Add cat',
              onPressed: _addCat,
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: cats.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _CatCard(
                cat: cats[i],
                onTap: () => _openProfile(cats[i]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CatCard extends StatelessWidget {
  const _CatCard({required this.cat, required this.onTap});

  final Cat cat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final details = [cat.breed, cat.ageLabel].whereType<String>().join(' · ');
    final note = cat.healthNotes != null
        ? 'Has health notes'
        : (cat.habits ?? 'No notes yet');

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: colors.primaryContainer,
                child: Icon(Icons.pets, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        details,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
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

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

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
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }
}
