import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../services/push_service.dart';
import '../../utils/app_icons.dart';
import '../../utils/constants.dart';
import '../../utils/palette.dart';
import '../../widgets/home_action_card.dart';
import '../../widgets/motion.dart';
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
    final AppUser? user = context.read<AuthProvider>().user;
    final String uid = user?.uid ?? 'demo';
    context.read<NotificationProvider>().bind(uid);
    if (AppConfig.useFirebase) {
      PushService.instance.saveToken(uid);
      // On-duty officers get real-time SOS pushes via the security topic.
      final bool isOfficer =
          user?.role == UserRole.security || user?.role == UserRole.admin;
      if (isOfficer) {
        PushService.instance.subscribeToSecurityAlerts();
      } else {
        PushService.instance.unsubscribeFromSecurityAlerts();
      }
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
    final String firstName = (auth.user?.fullName ?? 'there').split(' ').first;

    final List<Widget> tiles = <Widget>[
      HomeActionCard(
        icon: AppIcons.reportIncident,
        label: 'Report an\nIncident',
        color: Palette.greenBright,
        onTap: () => _open(const ReportCrimeScreen()),
      ),
      HomeActionCard(
        icon: AppIcons.anonymous,
        label: 'Anonymous\nReport',
        color: Palette.violet,
        onTap: () => _open(const ReportCrimeScreen(anonymous: true)),
      ),
      HomeActionCard(
        icon: AppIcons.myReports,
        label: 'My\nReports',
        color: Palette.teal,
        onTap: () => _open(const MyReportsScreen()),
      ),
      HomeActionCard(
        icon: AppIcons.notifications,
        label: 'Notifications',
        color: Palette.amber,
        badgeCount: notifications.unreadCount,
        onTap: () => _open(const NotificationsScreen()),
      ),
      HomeActionCard(
        icon: AppIcons.safetyTips,
        label: 'Safety\nTips',
        color: Palette.sky,
        onTap: () => _open(const SafetyTipsScreen()),
      ),
      HomeActionCard(
        icon: AppIcons.sos,
        label: 'Emergency\nSOS',
        color: Palette.danger,
        onTap: () => _open(const SosScreen()),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: _Greeting(
                firstName: firstName,
                photoUrl: auth.user?.photoUrl,
                onAvatarTap: () => _open(const ProfileScreen()),
                onSignOut: () => _confirmSignOut(auth),
              ),
            ),
            SliverToBoxAdapter(
              child: _SosBanner(onTap: () => _open(const SosScreen()))
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 120.ms)
                  .slideY(begin: 0.2, curve: Curves.easeOutCubic),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                child: Text('Quick actions',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 1.12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) => tiles[index]
                      .animate()
                      .fadeIn(duration: 380.ms, delay: (150 + index * 70).ms)
                      .slideY(begin: 0.25, curve: Curves.easeOutCubic),
                  childCount: tiles.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(AuthProvider auth) async {
    final bool? ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Sign out?',
                style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text('You will need to sign in again to report incidents.',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 22),
            PopButton(
              label: 'Sign out',
              color: Palette.danger,
              foreground: Colors.white,
              icon: AppIcons.logout,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    if (ok ?? false) await auth.signOut();
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.firstName,
    required this.photoUrl,
    required this.onAvatarTap,
    required this.onSignOut,
  });

  final String firstName;
  final String? photoUrl;
  final VoidCallback onAvatarTap;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final bool hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: Palette.greenGradient,
        borderRadius: BorderRadius.circular(30),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Palette.green.withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const _CampusPill(),
              const Spacer(),
              PressableScale(
                onTap: onSignOut,
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(AppIcons.logout, color: Colors.white, size: 18),
                ),
              ),
              const SizedBox(width: 10),
              PressableScale(
                onTap: onAvatarTap,
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Palette.lime,
                  foregroundColor: Palette.greenBlack,
                  backgroundImage: hasPhoto ? NetworkImage(photoUrl!) : null,
                  child: hasPhoto
                      ? null
                      : Text(
                          firstName.isNotEmpty ? firstName[0].toUpperCase() : '?',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('Hey $firstName 👋',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  )),
          const SizedBox(height: 2),
          Text(
            'Stay safe\non campus.',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontSize: 34,
                  height: 1.02,
                ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 450.ms)
        .slideY(begin: -0.12, curve: Curves.easeOutCubic);
  }
}

class _CampusPill extends StatelessWidget {
  const _CampusPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Palette.lime.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Palette.lime.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            height: 8,
            width: 8,
            decoration: const BoxDecoration(
              color: Palette.lime,
              shape: BoxShape.circle,
            ),
          )
              .animate(onPlay: (AnimationController c) => c.repeat(reverse: true))
              .fadeIn()
              .then()
              .fade(begin: 1, end: 0.3, duration: 900.ms),
          const SizedBox(width: 7),
          const Text('Federal Poly Ede',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              )),
        ],
      ),
    );
  }
}

class _SosBanner extends StatelessWidget {
  const _SosBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: PressableScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: Palette.dangerGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Palette.danger.withValues(alpha: 0.4),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(AppIcons.sos, color: Colors.white, size: 30),
              )
                  .animate(onPlay: (AnimationController c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1, end: 1.12, duration: 800.ms, curve: Curves.easeInOut),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Emergency SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 19,
                        )),
                    SizedBox(height: 2),
                    Text('Hold to alert campus security instantly',
                        style: TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
