import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../admin_dashboard/providers/dashboard_provider.dart';
import '../data/billing_repository.dart';
import '../domain/bill_model.dart';

final selectedBillingMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

final billStatusFilterProvider = StateProvider<String>((ref) => 'all');

final billSearchQueryProvider = StateProvider<String>((ref) => '');

class BillingNotifier extends AsyncNotifier<List<BillModel>> {
  @override
  Future<List<BillModel>> build() async {
    final selectedMonth = ref.watch(selectedBillingMonthProvider);
    return ref.read(billingRepositoryProvider).fetchBillsByMonth(selectedMonth);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final selectedMonth = ref.read(selectedBillingMonthProvider);
    state = await AsyncValue.guard(
      () => ref.read(billingRepositoryProvider).fetchBillsByMonth(selectedMonth),
    );
  }

  Future<int> generateBillsForSelectedMonth() async {
    final selectedMonth = ref.read(selectedBillingMonthProvider);
    final count = await ref
        .read(billingRepositoryProvider)
        .generateMonthlyBills(selectedMonth);
    await refresh();
    return count;
  }

  Future<void> markBillAsPaid({
    required String billId,
    required String method,
    String? notes,
  }) async {
    await ref.read(billingRepositoryProvider).adminMarkBillPaid(
          billId: billId,
          method: method,
          notes: notes,
        );
    await refresh();
    ref.invalidate(dashboardProvider);
  }

}

final billingProvider =
    AsyncNotifierProvider<BillingNotifier, List<BillModel>>(
  BillingNotifier.new,
);

class PendingVerificationsNotifier
    extends AsyncNotifier<List<PendingPaymentProof>> {
  @override
  Future<List<PendingPaymentProof>> build() async => ref.read(billingRepositoryProvider).fetchPendingVerifications();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(billingRepositoryProvider).fetchPendingVerifications(),
    );
  }

  Future<Map<String, dynamic>> verifyPayment({
    required String paymentId,
    required String decision,
    String? rejectionReason,
  }) async {
    final result = await ref.read(billingRepositoryProvider).adminVerifyPayment(
          paymentId: paymentId,
          decision: decision,
          rejectionReason: rejectionReason,
        );
    state = await AsyncValue.guard(build);
    ref.invalidate(billingProvider);
    ref.invalidate(dashboardProvider);
    return result;
  }
}

final pendingVerificationsProvider = AsyncNotifierProvider<
    PendingVerificationsNotifier, List<PendingPaymentProof>>(
  PendingVerificationsNotifier.new,
);

final filteredBillsProvider = Provider<List<BillModel>>((ref) {
  final billsAsync = ref.watch(billingProvider);
  final statusFilter = ref.watch(billStatusFilterProvider);
  final searchQuery = ref.watch(billSearchQueryProvider).trim().toLowerCase();

  final bills = billsAsync.valueOrNull ?? [];

  return bills.where((bill) {
    if (statusFilter != 'all' && bill.status != statusFilter) {
      return false;
    }

    if (searchQuery.isNotEmpty) {
      final nameMatch =
          bill.customerName?.toLowerCase().contains(searchQuery) ?? false;
      final phoneMatch =
          bill.customerPhone?.toLowerCase().contains(searchQuery) ?? false;
      final addressMatch =
          bill.customerAddressArea?.toLowerCase().contains(searchQuery) ?? false;
      if (!nameMatch && !phoneMatch && !addressMatch) {
        return false;
      }
    }

    return true;
  }).toList();
});
