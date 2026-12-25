import 'package:material_ui/material_ui.dart';

import '../../models/cat.dart';
import '../../widgets/cat_avatar.dart';
import 'cat_form_screen.dart';

/// Read-only profile of one cat, with an Edit button.
/// Later, sitters will see a version of this page for cats in their bookings.
class CatDetailScreen extends StatefulWidget {
  const CatDetailScreen({super.key, required this.cat, this.canEdit = true});

  final Cat cat;

  /// false = sitter is viewing: no Edit button
  final bool canEdit;

  @override
  State<CatDetailScreen> createState() => _CatDetailScreenState();
}

class _CatDetailScreenState extends State<CatDetailScreen> {
  late Cat _cat = widget.cat;

  Future<void> _edit() async {
    final result = await Navigator.of(context).push<CatFormResult>(
      MaterialPageRoute(builder: (_) => CatFormScreen(cat: _cat)),
    );
    if (!mounted || result == null) return;

    if (result.deleted) {
      Navigator.of(context).pop(); // cat is gone, go back to the list
    } else if (result.cat != null) {
      setState(() => _cat = result.cat!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Changes saved')),
      );
    }
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cat = _cat;
    final subtitle = [cat.breed, cat.ageLabel].whereType<String>().join(' · ');

    return Scaffold(
      appBar: AppBar(
        title: Text(cat.name),
        actions: [
          if (widget.canEdit)
            TextButton.icon(
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header: photo placeholder, name, breed · age
          Center(
            child: CatAvatar(photoUrl: cat.photoUrl, radius: 56),
          ),
          const SizedBox(height: 14),
          Text(
            cat.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 24),

          _Section(
            title: 'Basics',
            rows: [
              _InfoRow('Breed', cat.breed),
              _InfoRow(
                'Birth date',
                cat.birthDate == null ? null : _formatDate(cat.birthDate!),
              ),
            ],
          ),
          _Section(
            title: 'Daily care',
            rows: [
              _InfoRow('Diet', cat.diet),
              _InfoRow('Habits & personality', cat.habits),
            ],
          ),
          _Section(
            title: 'Health',
            highlight: cat.healthNotes != null,
            rows: [
              _InfoRow('Health notes / medication', cat.healthNotes),
              _InfoRow('Vet / clinic', cat.vetName),
              _InfoRow('Vet phone', cat.vetPhone),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow {
  const _InfoRow(this.label, this.value);
  final String label;
  final String? value;
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.rows,
    this.highlight = false,
  });

  final String title;
  final List<_InfoRow> rows;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        margin: EdgeInsets.zero,
        color: highlight ? colors.errorContainer.withValues(alpha: 0.35) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              for (final row in rows) ...[
                const SizedBox(height: 12),
                Text(
                  row.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  row.value ?? 'Not added yet',
                  style: row.value == null
                      ? TextStyle(
                          color: colors.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        )
                      : const TextStyle(fontSize: 15),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
