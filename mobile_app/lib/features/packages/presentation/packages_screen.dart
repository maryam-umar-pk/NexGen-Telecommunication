import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/package_model.dart';
import '../providers/packages_provider.dart';
import 'package_form_sheet.dart';

class PackagesScreen extends ConsumerWidget {
  const PackagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final packagesAsync = ref.watch(packagesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        appBar: AppBar(
          title: const Text('Internet Packages'),
          backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          foregroundColor: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          elevation: 0,
          bottom: TabBar(
            indicatorColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            labelColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            unselectedLabelColor: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            labelStyle: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            tabs: const [
              Tab(text: 'Active Packages'),
              Tab(text: 'Archived'),
            ],
          ),
        ),
        body: packagesAsync.when(
          data: (packages) {
            final active = packages.where((p) => !p.isArchived).toList();
            final archived = packages.where((p) => p.isArchived).toList();

            return TabBarView(
              children: [
                _PackageListView(
                  packages: active,
                  isArchivedTab: false,
                  onRefresh: () => ref.read(packagesProvider.notifier).refresh(),
                ),
                _PackageListView(
                  packages: archived,
                  isArchivedTab: true,
                  onRefresh: () => ref.read(packagesProvider.notifier).refresh(),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => ErrorStateView(
            message: error.toString(),
            onRetry: () => ref.read(packagesProvider.notifier).refresh(),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => PackageFormSheet.show(context),
          backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          foregroundColor: isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent,
          icon: const Icon(Icons.add),
          label: const Text('Add Package'),
        ),
      ),
    );
  }
}

class _PackageListView extends StatelessWidget {
  const _PackageListView({
    required this.packages,
    required this.isArchivedTab,
    required this.onRefresh,
  });

  final List<PackageModel> packages;
  final bool isArchivedTab;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (packages.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: EmptyStateView(
                title: isArchivedTab ? 'No Archived Packages' : 'No Active Packages',
                message: isArchivedTab
                    ? 'Archived packages will appear here.'
                    : 'Get started by creating your first internet package.',
                icon: isArchivedTab ? Icons.archive_outlined : Icons.wifi_off_outlined,
                actionButtonText: isArchivedTab ? null : 'Add Package',
                onActionPressed: isArchivedTab ? null : () => PackageFormSheet.show(context),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: packages.length,
        itemBuilder: (context, index) {
          final pkg = packages[index];
          return _PackageCard(package: pkg);
        },
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.package});

  final PackageModel package;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: isDark ? AppColors.darkCard : AppColors.lightCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => PackageFormSheet.show(context, package: package),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          package.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (package.description != null && package.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            package.description!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  StatusBadge(
                    type: StatusBadgeType.active,
                    customText: package.speedLabel,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monthly Price',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rs. ${package.monthlyPricePkr}/mo',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Subscribers',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 16,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${package.activeSubscriberCount} active',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
