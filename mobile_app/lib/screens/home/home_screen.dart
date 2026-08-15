import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../services/push_service.dart';
import '../../utils/app_icons.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';
import '../../widgets/home_action_card.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../report/report_crime_screen.dart';
import '../reports/my_reports_screen.dart';
import '../safety/safety_tips_screen.dart';
import '../sos/sos_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    final String uid = context.read<AuthProvider>().user?.uid ?? 'demo';
    context.read<NotificationProvider>().bind(uid);
    // Register this device for push broadcasts.
    if (AppConfig.useFirebase) {
      PushService.instance.saveToken(uid);
    }
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final NotificationProvider notifications =
        context.watch<NotificationProvider>();
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String firstName =
        (auth.user?.fullName ?? 'there').split(' ').first;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: <Widget>[
                    GestureDetector(
                      onTap: () => _open(const ProfileScreen()),
                      child: CircleAvatar(
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer,
                        backgroundImage: (auth.user?.photoUrl != null &&
                                auth.user!.photoUrl!.isNotEmpty)
                            ? NetworkImage(auth.user!.photoUrl!)
                            : null,
                        child: (auth.user?.photoUrl == null ||
                                (auth.user?.photoUrl?.isEmpty ?? true))
                            ? Text(firstName.isNotEmpty
                                ? firstName[0].toUpperCase()
                                : '?')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Hello, $firstName',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          Text('Stay safe on campus',
                              style:
                                  Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      )),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => _confirmSignOut(auth),
                      icon: const Icon(AppIcons.logout),
                      tooltip: 'Sign out',
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: _SosBanner(onTap: () => _open(const SosScreen()))),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid(
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 1.15,
                ),
                delegate: SliverChildListDelegate(<Widget>[
                  HomeActionCard(
                    icon: AppIcons.reportIncident,
                    label: 'Report an Incident',
                    onTap: () => _open(const ReportCrimeScreen()),
                  ),
                  HomeActionCard(
                    icon: AppIcons.anonymous,
                    label: 'Anonymous Report',
                    color: Colors.deepPurple,
                    onTap: () =>
                        _open(const ReportCrimeScreen(anonymous: true)),
                  ),
                  HomeActionCard(
                    icon: AppIcons.myReports,
                    label: 'My Reports',
                    color: Colors.teal,
                    onTap: () => _open(const MyReportsScreen()),
                  ),
                  HomeActionCard(
                    icon: AppIcons.notifications,
                    label: 'Notifications',
                    color: Colors.orange.shade800,
                    badgeCount: notifications.unreadCount,
                    onTap: () => _open(const NotificationsScreen()),
                  ),
                  HomeActionCard(
                    icon: AppIcons.safetyTips,
                    label: 'Safety Tips',
                    color: Colors.blue.shade700,
                    onTap: () => _open(const SafetyTipsScreen()),
                  ),
                  HomeActionCard(
                    icon: AppIcons.sos,
                    label: 'Emergency SOS',
                    color: AppTheme.danger,
                    onTap: () => _open(const SosScreen()),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(AuthProvider auth) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign in again to report incidents.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok ?? false) await auth.signOut();
  }
}

class _SosBanner extends StatelessWidget {
  const _SosBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Material(
        color: AppTheme.danger,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                const Icon(AppIcons.sos, color: Colors.white, size: 34),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const <Widget>[
                      Text(
                        'Emergency SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        'Tap to alert campus security with your location',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(AppIcons.chevron, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
