import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pnestaffapp/core/extensions/context_extensions.dart';
import 'package:pnestaffapp/core/router/app_routes.dart';
import 'package:pnestaffapp/core/theme/extensions/app_colors_x.dart';
import 'package:pnestaffapp/core/theme/tokens/app_radii.dart';
import 'package:pnestaffapp/core/theme/tokens/app_spacing.dart';
import 'package:pnestaffapp/core/widgets/fade_slide_in.dart';
import 'package:pnestaffapp/features/auth/domain/entities/employee.dart';
import 'package:pnestaffapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:pnestaffapp/features/home/presentation/widgets/notification_permission_prompt.dart';

/// Home: who is signed in and where they work, from the LC Portal employee
/// record. Only real data appears here: no placeholder tiles (App Review 2.1
/// and Play's minimum-functionality policy reject "coming soon" UI). New
/// features add their entry points here once they work.
class HomePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final employee = context.select<AuthBloc, Employee?>(
      (bloc) => bloc.state.employee,
    );

    return NotificationPermissionPrompt(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.homeTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_outline_rounded),
              tooltip: l10n.profileTitle,
              onPressed: () => context.push(AppRoutes.profile),
            ),
          ],
        ),
        body: FadeSlideIn(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Text(
                    employee == null
                        ? l10n.homeTitle
                        : l10n.greeting(employee.fullName),
                    style: context.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (employee != null && employee.roles.isNotEmpty) ...[
                    const Gap(AppSpacing.xxs),
                    Text(
                      employee.roles.join(' · '),
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (employee != null) ...[
                    const Gap(AppSpacing.lg),
                    _AccountCard(employee: employee),
                    const Gap(AppSpacing.lg),
                    Text(
                      l10n.storesLabel,
                      style: context.textTheme.titleMedium,
                    ),
                    const Gap(AppSpacing.sm),
                    if (employee.stores.isEmpty)
                      Text(
                        l10n.noStores,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      )
                    else
                      for (final store in employee.stores)
                        _StoreCard(store: store),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const new({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final activeStores = employee.stores.where((s) => s.active).length;
    final statusColor = employee.active
        ? context.colors.success
        : context.colorScheme.error;
    return Card(
      child: InkWell(
        borderRadius: AppRadii.brLg,
        onTap: () => context.push(AppRoutes.profile),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colorScheme.primaryContainer,
                  borderRadius: AppRadii.brMd,
                ),
                child: Icon(
                  Icons.badge_outlined,
                  color: context.colorScheme.onPrimaryContainer,
                ),
              ),
              const Gap(AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.employeeIdValue(employee.id),
                      style: context.textTheme.titleMedium,
                    ),
                    const Gap(AppSpacing.xxs),
                    Text(
                      l10n.activeStoresCount(activeStores),
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                employee.active
                    ? Icons.check_circle_outline
                    : Icons.cancel_outlined,
                color: statusColor,
                semanticLabel: employee.active
                    ? l10n.activeLabel
                    : l10n.inactiveLabel,
              ),
              const Gap(AppSpacing.xs),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  const new({required this.store});

  final EmployeeStore store;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.store_mall_directory_outlined,
          color: context.colorScheme.primary,
        ),
        title: Text(l10n.storeNumberValue(store.storeNumber)),
        subtitle: store.status == null ? null : Text(store.status!),
        trailing: Icon(
          store.active ? Icons.check_circle : Icons.remove_circle_outline,
          color: store.active
              ? context.colors.success
              : context.colorScheme.onSurfaceVariant,
          semanticLabel: store.active ? l10n.activeLabel : l10n.inactiveLabel,
        ),
      ),
    );
  }
}
