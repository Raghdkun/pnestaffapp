import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pnestaffapp/core/background/background_task_service.dart';
import 'package:pnestaffapp/core/config/flavor.dart';
import 'package:pnestaffapp/core/constants/app_constants.dart';
import 'package:pnestaffapp/core/di/injection.dart';
import 'package:pnestaffapp/core/extensions/context_extensions.dart';
import 'package:pnestaffapp/core/permissions/permission_service.dart';
import 'package:pnestaffapp/core/router/app_routes.dart';
import 'package:pnestaffapp/core/widgets/privacy_policy_link.dart';
import 'package:pnestaffapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:pnestaffapp/features/auth/presentation/bloc/auth_event.dart';

class SettingsPage extends StatelessWidget {
  const new({super.key});

  /// Asks for permission; once the OS stops showing the dialog (denied
  /// permanently), opens the system settings page instead.
  Future<void> _manageNotifications(BuildContext context) async {
    final l10n = context.l10n;
    final permissions = getIt<PermissionService>();
    if (await permissions.isPermanentlyDenied(AppPermission.notifications)) {
      await permissions.openSettings();
      return;
    }
    final granted = await permissions.request(AppPermission.notifications);
    if (context.mounted) {
      context.showSnack(
        granted ? l10n.notificationsEnabled : l10n.notificationsDenied,
      );
    }
  }

  Future<void> _enableBackgroundSync(BuildContext context) async {
    await getIt<BackgroundTaskService>().registerPeriodicSync();
    if (context.mounted) {
      context.showSnack('Background sync scheduled (every 60 min)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDev = getIt<FlavorConfig>().isDev;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: Text(l10n.profileTitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(AppRoutes.profile),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(l10n.appearanceTitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.go(AppRoutes.appearance),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(l10n.notificationsTitle),
            subtitle: Text(l10n.notificationsSettingSubtitle),
            onTap: () => _manageNotifications(context),
          ),
          // Developer tool, dev flavor only: background tasks are still stubs,
          // and store builds must not show test UI (App Review 2.1).
          if (isDev)
            ListTile(
              leading: const Icon(Icons.sync_rounded),
              title: const Text('Background sync (dev)'),
              subtitle: const Text('Register a periodic WorkManager task'),
              onTap: () => _enableBackgroundSync(context),
            ),
          if (AppConstants.privacyPolicyUrl != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l10n.privacyPolicy),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => openPrivacyPolicy(context),
            ),
          ],
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.logout_rounded,
              color: context.colorScheme.error,
            ),
            title: Text(
              l10n.logoutButton,
              style: TextStyle(color: context.colorScheme.error),
            ),
            onTap: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
        ],
      ),
    );
  }
}
