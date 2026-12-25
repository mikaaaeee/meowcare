import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_constants.dart';
import '../../models/sitter_profile.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';
import '../../services/sitter_service.dart';
import '../../widgets/confirm_sign_out.dart';
import '../common/change_password_screen.dart';
import '../common/edit_profile_screen.dart';
import 'edit_sitter_profile_screen.dart';

/// The sitter's Profile tab: approval status, their public profile, log out.
class SitterProfileTab extends StatefulWidget {
  const SitterProfileTab({super.key});

  @override
  State<SitterProfileTab> createState() => _SitterProfileTabState();
}

class _SitterProfileTabState extends State<SitterProfileTab> {
  late Future<_SitterData> _dataFuture = _load();

  Future<_SitterData> _load() async {
    final client = Supabase.instance.client;
    final results = await Future.wait([
      SitterService.fetchMyProfile(),
      SitterService.fetchMyPhone(),
      client
          .from('profiles')
          .select('full_name, photo_url')
          .eq('id', SitterService.userId)
          .maybeSingle(),
    ]);
    final nameRow = results[2] as Map<String, dynamic>?;
    return _SitterData(
      profile: results[0] as SitterProfile?,
      phone: results[1] as String?,
      fullName: nameRow?['full_name'] as String? ?? '',
      photoUrl: nameRow?['photo_url'] as String?,
    );
  }

  Future<void> _reload() async {
    final future = _load();
    setState(() => _dataFuture = future);
    await future;
  }

  Future<void> _edit(_SitterData data) async {
    final saved = await Navigator.of(context).push<SitterProfile>(
      MaterialPageRoute(
        builder: (_) => EditSitterProfileScreen(
          profile: data.profile,
          phone: data.phone,
          photoUrl: data.photoUrl,
          fullName: data.fullName,
        ),
      ),
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved')),
      );
      _reload();
    }
  }

  /// Sitters set their photo and number in the sitter profile form,
  /// so here they only change their name.
  Future<void> _editName(_SitterData data) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          profile: MyProfile(
            fullName: data.fullName,
            photoUrl: data.photoUrl,
            phone: data.phone,
          ),
          includePhotoAndPhone: false,
        ),
      ),
    );
    if (saved == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        actions: [
          TextButton(
            onPressed: () => confirmAndSignOut(context),
            child: const Text('Log out'),
          ),
        ],
      ),
      body: FutureBuilder<_SitterData>(
        future: _dataFuture,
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

          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _Header(name: data.fullName, photoUrl: data.photoUrl),
                const SizedBox(height: 20),
                _StatusBanner(profile: data.profile),
                const SizedBox(height: 20),
                if (data.profile == null)
                  FilledButton.icon(
                    onPressed: () => _edit(data),
                    icon: const Icon(Icons.edit),
                    label: const Text('Set up my sitter profile'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  )
                else ...[
                  _ProfileDetails(profile: data.profile!, phone: data.phone),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => _edit(data),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit profile'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                // Account settings (name, password)
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: const Text('Change name'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _editName(data),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: const Text('Change password'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ChangePasswordScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SitterData {
  const _SitterData({
    required this.profile,
    required this.phone,
    required this.fullName,
    this.photoUrl,
  });

  final SitterProfile? profile;
  final String? phone;
  final String fullName;
  final String? photoUrl;
}

class _Header extends StatelessWidget {
  const _Header({required this.name, this.photoUrl});
  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: colors.primaryContainer,
          backgroundImage: photoUrl == null ? null : NetworkImage(photoUrl!),
          onBackgroundImageError: photoUrl == null ? null : (_, _) {},
          child: photoUrl == null
              ? Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: TextStyle(
                    fontSize: 24,
                    color: colors.onPrimaryContainer,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: Theme.of(context).textTheme.titleMedium),
              Text(
                '$email · Cat sitter',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Three states: no profile yet / waiting for approval / approved.
class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.profile});
  final SitterProfile? profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final (IconData icon, String title, String body, Color bg, Color fg) =
        switch (profile) {
      null => (
          Icons.info_outline,
          'Complete your profile',
          'Pawrents can\'t find you until you set up your sitter profile.',
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      SitterProfile(isApproved: false) => (
          Icons.hourglass_top,
          'Waiting for approval',
          'MeowCare is reviewing your profile. You\'ll appear in search once approved.',
          const Color(0xFFFEF3C7),
          const Color(0xFF92400E),
        ),
      _ => (
          Icons.verified,
          'Approved',
          'Your profile is live. Pawrents near you can find and book you.',
          const Color(0xFFDCFCE7),
          const Color(0xFF166534),
        ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                ),
                const SizedBox(height: 2),
                Text(body, style: TextStyle(color: fg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.profile, required this.phone});

  final SitterProfile profile;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final price = profile.pricePerVisit;
    final priceText = price == null
        ? 'Not set'
        : 'RM ${price == price.roundToDouble() ? price.toStringAsFixed(0) : price.toStringAsFixed(2)} / visit';
    final experience = profile.experienceYears;

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 15)),
            ],
          ),
        );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row('About', profile.bio ?? '—'),
            row('Price', priceText),
            row(
              'Experience',
              experience == null
                  ? '—'
                  : '$experience year${experience == 1 ? '' : 's'} with cats',
            ),
            row('Area', profile.area ?? '—'),
            row(
              'Services',
              profile.services.isEmpty ? '—' : profile.services.join(', '),
            ),
            row(
              'Available days',
              profile.availableDays.isEmpty
                  ? '—'
                  : profile.availableDays
                      .map((d) => AppConstants.days[d] ?? d)
                      .join(', '),
            ),
            row('WhatsApp (private)', phone ?? 'Not added'),
          ],
        ),
      ),
    );
  }
}
