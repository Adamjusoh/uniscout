import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'screens/admin_screens.dart';
import 'screens/auth_screen.dart';
import 'screens/organizer_screens.dart';
import 'screens/participant_screens.dart';
import 'services/api_service.dart';
import 'widgets/shared_widgets.dart';

void main() {
  runApp(const UniScoutApp());
}

/// Root UniScout Flutter Application.
class UniScoutApp extends StatefulWidget {
  const UniScoutApp({super.key, this.httpClient});

  final http.Client? httpClient;

  @override
  State<UniScoutApp> createState() => _UniScoutAppState();
}

class _UniScoutAppState extends State<UniScoutApp> {
  late final UniScoutController _controller;

  @override
  void initState() {
    super.initState();
    _controller = UniScoutController(httpClient: widget.httpClient);
    _controller.checkServerHealth();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'UniScout',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: UniScoutColors.primary,
              surface: UniScoutColors.surface,
            ),
            scaffoldBackgroundColor: UniScoutColors.background,
          ),
          home: _controller.currentUser == null
              ? AuthScreen(controller: _controller)
              : _MainShell(controller: _controller),
        );
      },
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell({required this.controller});

  final UniScoutController controller;

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _tabIndex = 0;
  String _lastAccountId = '';

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of UniScout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: UniScoutColors.danger,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.controller.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final role = c.currentRole;
    if (c.currentAccountId != _lastAccountId) {
      _lastAccountId = c.currentAccountId;
      _tabIndex = 0;
    }

    final tabs = switch (role) {
      'admin' => [
          (
            'Approvals',
            Icons.fact_check_outlined,
            AdminApprovalsTab(controller: c),
          ),
          (
            'Analytics',
            Icons.bar_chart_outlined,
            AdminAnalyticsTab(controller: c),
          ),
          (
            'Management',
            Icons.apartment_outlined,
            AdminManagementTab(controller: c),
          ),
          ('Profile', Icons.person_outline, RoleProfileTab(controller: c)),
        ],
      'organizer' => [
          ('Explore', Icons.explore_outlined, ExploreEventsTab(controller: c)),
          (
            'Events',
            Icons.calendar_today_outlined,
            OrganizerEventsTab(controller: c),
          ),
          ('Map', Icons.location_on_outlined, CampusMapTab(controller: c)),
          ('Profile', Icons.person_outline, RoleProfileTab(controller: c)),
        ],
      _ => [
          ('Explore', Icons.explore_outlined, ExploreEventsTab(controller: c)),
          (
            'Events',
            Icons.calendar_today_outlined,
            TicketsAndBookmarksTab(controller: c),
          ),
          ('Map', Icons.location_on_outlined, CampusMapTab(controller: c)),
          (
            'Profile',
            Icons.person_outline,
            ParticipantProfileTab(controller: c),
          ),
        ],
    };

    final safeIdx = _tabIndex.clamp(0, tabs.length - 1);
    final unread = c.unreadNotificationCount;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Row(
          children: [
            Text(
              role == 'admin' ? 'UniScout Admin' : 'UniScout',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: UniScoutColors.primarySoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                role.toUpperCase(),
                style: const TextStyle(
                  color: UniScoutColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => _openNotifications(context),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Refresh Data',
            onPressed: c.isLoading ? null : c.refreshFromServer,
            icon: c.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Server Settings',
            onPressed: () => showDbSettingsDialog(context, c),
            icon: Icon(
              c.isConnected ? Icons.cloud_done_outlined : Icons.cloud_off,
              color: c.isConnected
                  ? UniScoutColors.success
                  : UniScoutColors.danger,
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => _confirmSignOut(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!c.isConnected && c.lastError != null)
            MaterialBanner(
              backgroundColor: UniScoutColors.danger.withValues(alpha: 0.08),
              leading: const Icon(Icons.cloud_off, color: UniScoutColors.danger),
              content: Text(
                c.lastError!,
                style: const TextStyle(fontSize: 12),
              ),
              actions: [
                TextButton(
                  onPressed: () => showDbSettingsDialog(context, c),
                  child: const Text('Settings'),
                ),
                TextButton(
                  onPressed: c.refreshFromServer,
                  child: const Text('Retry'),
                ),
              ],
            ),
          Expanded(child: tabs[safeIdx].$3),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: switch (role) {
          'organizer' => 'Create Campus Event',
          'admin' => 'Manage Users & Organizations',
          _ => 'Recommended For You',
        },
        backgroundColor: UniScoutColors.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        onPressed: () {
          if (role == 'organizer') {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CreateEditEventScreen(controller: c),
              ),
            );
          } else if (role == 'admin') {
            setState(() => _tabIndex = 2);
          } else {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RecommendedForYouScreen(controller: c),
              ),
            );
          }
        },
        child: Icon(
          switch (role) {
            'organizer' => Icons.add,
            'admin' => Icons.manage_accounts_outlined,
            _ => Icons.auto_awesome,
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIdx,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: tabs
            .map(
              (t) => NavigationDestination(
                icon: Icon(t.$2),
                label: t.$1,
              ),
            )
            .toList(),
      ),
    );
  }
}
