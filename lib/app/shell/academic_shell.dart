import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/theme_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../features/auth/presentation/auth_controller.dart';

class NavItem {
  const NavItem({
    required this.label,
    required this.icon,
    required this.route,
  });
  final String label;
  final IconData icon;
  final String route;
}

const academicNavItems = [
  NavItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      route: '/academic/dashboard'),
  NavItem(
      label: 'Academic Structure',
      icon: Icons.account_tree_outlined,
      route: '/academic/structure'),
  NavItem(
      label: 'Course Catalog',
      icon: Icons.menu_book_outlined,
      route: '/academic/courses'),
  NavItem(
      label: 'Curriculum',
      icon: Icons.schema_outlined,
      route: '/academic/curriculum'),
  NavItem(
      label: 'Prerequisites',
      icon: Icons.device_hub_outlined,
      route: '/academic/prerequisites'),
  NavItem(
      label: 'LMS Content',
      icon: Icons.folder_outlined,
      route: '/academic/lms'),
  NavItem(
      label: 'Enrollment',
      icon: Icons.how_to_reg_outlined,
      route: '/academic/enrollment'),
  NavItem(
      label: 'Reports',
      icon: Icons.bar_chart_outlined,
      route: '/academic/reports'),
  NavItem(
      label: 'Parents',
      icon: Icons.family_restroom_outlined,
      route: '/academic/parents'),
  NavItem(
      label: 'Student Enrollment',
      icon: Icons.school_outlined,
      route: '/academic/student-enrollment'),
  NavItem(
      label: 'Teacher Enrollment',
      icon: Icons.badge_outlined,
      route: '/academic/teacher-enrollment'),
  NavItem(
      label: 'Session Mgmt',
      icon: Icons.event_outlined,
      route: '/academic/sessions'),
  NavItem(
      label: 'Active Session Info',
      icon: Icons.info_outline,
      route: '/academic/active-session'),
  NavItem(
      label: 'Timetable',
      icon: Icons.calendar_month_outlined,
      route: '/academic/timetable'),
];

final sidebarCollapsedProvider = StateProvider<bool>((ref) => false);

class AcademicShell extends ConsumerWidget {
  const AcademicShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AppConstants.desktopBreakpoint;
        final sidebar = AppSidebar(
          collapsed: wide && collapsed,
          onToggle: () =>
              ref.read(sidebarCollapsedProvider.notifier).state = !collapsed,
        );

        return Scaffold(
          drawer: wide ? null : Drawer(child: sidebar),
          body: Stack(
            children: [
              Row(
                children: [
                  if (wide) sidebar,
                  Expanded(
                    child: Column(
                      children: [
                        const AppTopBar(),
                        Expanded(
                          child: ColoredBox(
                            color: Theme.of(context).colorScheme.surface,
                            child: child,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                right: 20,
                bottom: 20,
                child: FloatingActionButton(
                  heroTag: 'theme-toggle',
                  tooltip:
                      isDark ? 'Corporate Trust Light' : 'Midnight Blue Dark',
                  onPressed: () =>
                      ref.read(themeModeProvider.notifier).toggle(),
                  child: Icon(isDark
                      ? Icons.wb_sunny_outlined
                      : Icons.dark_mode_outlined),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppSidebar extends ConsumerWidget {
  const AppSidebar(
      {super.key, required this.collapsed, required this.onToggle});
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final location = GoRouterState.of(context).uri.path;
    final width = collapsed ? 76.0 : 224.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      color: tokens.sidebarBackground,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 8, 12),
            child: Row(
              children: [
                if (!collapsed) ...[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.school_outlined,
                      color: Theme.of(context).colorScheme.onPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (!collapsed)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: tokens.heading,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        Text(
                          AppConstants.moduleName,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: tokens.sidebarMuted,
                                    letterSpacing: 0.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  )
                else
                  const Spacer(),
                IconButton(
                  tooltip: collapsed ? 'Expand' : 'Collapse',
                  onPressed: onToggle,
                  icon: Icon(
                    collapsed ? Icons.chevron_right : Icons.chevron_left,
                    color: tokens.sidebarForeground,
                  ),
                ),
              ],
            ),
          ),
          Divider(
              color: Theme.of(context).colorScheme.outlineVariant, height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final item in academicNavItems)
                  _NavTile(
                    item: item,
                    collapsed: collapsed,
                    active: location == item.route ||
                        location.startsWith('${item.route}/'),
                    onTap: () {
                      if (Scaffold.of(context).hasDrawer &&
                          Scaffold.of(context).isDrawerOpen) {
                        Navigator.of(context).pop();
                      }
                      context.go(item.route);
                    },
                  ),
              ],
            ),
          ),
          Divider(
              color: Theme.of(context).colorScheme.outlineVariant, height: 1),
          _NavTile(
            item: const NavItem(
              label: 'Sign Out',
              icon: Icons.logout,
              route: '/login',
            ),
            collapsed: collapsed,
            active: false,
            onTap: () async {
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.collapsed,
    required this.active,
    required this.onTap,
  });

  final NavItem item;
  final bool collapsed;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: active ? tokens.sidebarActiveBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: active
                ? Border(
                    left: BorderSide(color: tokens.sidebarAccent, width: 3),
                  )
                : null,
          ),
          padding: EdgeInsets.only(left: active ? 9 : 12, right: 8),
          child: Row(
            children: [
              Icon(
                item.icon,
                size: 20,
                color: active
                    ? tokens.sidebarActiveForeground
                    : tokens.sidebarMuted,
              ),
              if (!collapsed) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          color: active
                              ? tokens.sidebarActiveForeground
                              : tokens.sidebarForeground,
                        ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AppToastHelper {
  static void snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class AppTopBar extends ConsumerStatefulWidget {
  const AppTopBar({super.key});

  @override
  ConsumerState<AppTopBar> createState() => _AppTopBarState();
}

class _AppTopBarState extends ConsumerState<AppTopBar> {
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _now = DateTime.now());
      return true;
    });
  }

  String _pageTitle(String path) {
    for (final item in academicNavItems) {
      if (path == item.route) return item.label;
    }
    if (path.contains('profile')) return 'My Profile';
    if (path.contains('settings')) return 'Account Settings';
    return 'Academic';
  }

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final title = _pageTitle(path);
    final user = ref.watch(authControllerProvider).valueOrNull;
    final wide =
        MediaQuery.sizeOf(context).width >= AppConstants.tabletBreakpoint;
    final tokens = context.tokens;
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Row(
          children: [
            if (MediaQuery.sizeOf(context).width <
                AppConstants.desktopBreakpoint)
              IconButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu),
              ),
            Expanded(
              flex: 2,
              child: Text.rich(
                TextSpan(
                  text: 'Home  >  Academic  >  ',
                  style: Theme.of(context).textTheme.bodySmall,
                  children: [
                    TextSpan(
                      text: title,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: tokens.heading,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (wide)
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextField(
                    readOnly: true,
                    onTap: () => AppToastHelper.snack(context,
                        'Use the filters available on each module page.'),
                    decoration: const InputDecoration(
                      hintText: 'Search academic records...',
                      prefixIcon: Icon(Icons.search, size: 18),
                      isDense: true,
                    ),
                  ),
                ),
              )
            else
              IconButton(
                tooltip: 'Search academic records',
                onPressed: () => AppToastHelper.snack(
                    context, 'Use the filters available on each module page.'),
                icon: const Icon(Icons.search),
              ),
            const SizedBox(width: 8),
            Text(
              DateFormat('h:mm:ss a').format(_now),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => AppToastHelper.snack(
                  context, 'There are no new notifications.'),
              icon: const Icon(Icons.notifications_none),
            ),
            InkWell(
              onTap: () => context.go('/academic/profile'),
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: scheme.primary,
                      child: Text(
                        user?.initial ?? '',
                        style: TextStyle(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (wide) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.fullName ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              user?.role ?? '',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'profile') context.go('/academic/profile');
                        if (v == 'settings') context.go('/academic/settings');
                        if (v == 'out') {
                          ref.read(authControllerProvider.notifier).logout();
                          context.go('/login');
                        }
                      },
                      itemBuilder: (ctx) => const [
                        PopupMenuItem(
                            value: 'profile', child: Text('My Profile')),
                        PopupMenuItem(
                            value: 'settings', child: Text('Account Settings')),
                        PopupMenuItem(value: 'out', child: Text('Sign Out')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
