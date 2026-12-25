import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/cat_service.dart';
import '../../services/profile_service.dart';
import '../../widgets/confirm_sign_out.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

/// The pawrent's Profile tab: who they are, a small summary,
/// and account actions.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.role});

  final String role;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<_ProfileData> _future = _load();

  Future<_ProfileData> _load() async {
    final results = await Future.wait([
      ProfileService.fetchMyProfile(),
      CatService.fetchMyCats(),
      BookingService.fetchMyBookingsAsOwner(),
    ]);
    return _ProfileData(
      profile: results[0] as MyProfile,
      catCount: (results[1] as List).length,
      bookingCount: (results[2] as List).length,
    );
  }

  @override
  void initState() {
    super.initState();
    // Booking count changes when a booking is made or cancelled
    BookingService.changes.addListener(_reload);
  }

  @override
  void dispose() {
    BookingService.changes.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final future = _load();
    setState(() => _future = future);
    await future;
  }

  Future<void> _edit(MyProfile profile) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(profile: profile)),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved')),
      );
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: FutureBuilder<_ProfileData>(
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

          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _reload,
            child: Center(
              // On wide screens (laptop), keep it a comfortable width
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _Header(profile: data.profile, role: widget.role),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _StatBox(
                            icon: Icons.pets,
                            value: '${data.catCount}',
                            label: data.catCount == 1 ? 'cat' : 'cats',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatBox(
                            icon: Icons.event_note,
                            value: '${data.bookingCount}',
                            label: data.bookingCount == 1 ? 'booking' : 'bookings',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.edit_outlined),
                            title: const Text('Edit profile'),
                            subtitle: const Text('Name, photo and WhatsApp number'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _edit(data.profile),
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
                    const SizedBox(height: 20),

                    OutlinedButton.icon(
                      onPressed: () => confirmAndSignOut(context),
                      icon: const Icon(Icons.logout),
                      label: const Text('Log out'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'MeowCare v1.0',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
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

class _ProfileData {
  const _ProfileData({
    required this.profile,
    required this.catCount,
    required this.bookingCount,
  });

  final MyProfile profile;
  final int catCount;
  final int bookingCount;
}

class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.role});

  final MyProfile profile;
  final String role;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = profile.fullName.isEmpty ? 'Your name' : profile.fullName;
    final photo = profile.photoUrl;
    final roleLabel = role == 'sitter' ? 'Cat sitter' : 'Pawrent';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: colors.primaryContainer,
              backgroundImage: photo == null ? null : NetworkImage(photo),
              onBackgroundImageError: photo == null ? null : (_, _) {},
              child: photo == null
                  ? Text(
                      name[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 28,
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
                  Text(
                    name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ProfileService.email,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Tag(icon: Icons.pets, text: roleLabel),
                      _Tag(
                        icon: Icons.chat_outlined,
                        text: profile.phone ?? 'No WhatsApp number',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.onPrimaryContainer),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 12, color: colors.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(width: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
