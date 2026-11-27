import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../billing/providers/billing_provider.dart';
import '../data/dashboard_repository.dart';

class DashboardNotifier extends AsyncNotifier<DashboardKpis> {
  @override
  Future<DashboardKpis> build() async {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    return ref.read(dashboardRepositoryProvider).fetchDashboardKpis(currentMonth);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    state = await AsyncValue.guard(
      () => ref.read(dashboardRepositoryProvider).fetchDashboardKpis(currentMonth),
    );
  }

  Future<int> generateMissingBills() async {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final count = await ref
        .read(dashboardRepositoryProvider)
        .generateMissingBills(currentMonth);
    ref.invalidate(billingProvider);
    await refresh();
    return count;
  }
}

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardKpis>(
  DashboardNotifier.new,
);
