import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../billing/data/billing_repository.dart';
import '../../billing/domain/bill_model.dart';
import '../../billing/providers/billing_provider.dart';

final dueSoonBillsProvider = Provider<List<BillModel>>((ref) {
  final billsAsync = ref.watch(billingProvider);
  final bills = billsAsync.valueOrNull ?? [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  return bills.where((bill) {
    if (!bill.isUnpaid && !bill.isOverdue) return false;
    if (bill.dueDate == null) return false;
    final due = DateTime(bill.dueDate!.year, bill.dueDate!.month, bill.dueDate!.day);
    final diff = due.difference(today).inDays;
    return diff >= 1 && diff <= 3;
  }).toList();
});

final dueTodayBillsProvider = Provider<List<BillModel>>((ref) {
  final billsAsync = ref.watch(billingProvider);
  final bills = billsAsync.valueOrNull ?? [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  return bills.where((bill) {
    if (!bill.isUnpaid) return false;
    if (bill.dueDate == null) return false;
    final due = DateTime(bill.dueDate!.year, bill.dueDate!.month, bill.dueDate!.day);
    return due.isAtSameMomentAs(today);
  }).toList();
});

final overdueBillsProvider = Provider<List<BillModel>>((ref) {
  final billsAsync = ref.watch(billingProvider);
  final bills = billsAsync.valueOrNull ?? [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  return bills.where((bill) {
    if (bill.isPaid) return false;
    if (bill.isOverdue) return true;
    if (bill.isUnpaid && bill.dueDate != null) {
      final due = DateTime(bill.dueDate!.year, bill.dueDate!.month, bill.dueDate!.day);
      return due.isBefore(today);
    }
    return false;
  }).toList();
});

class RemindersNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    // No initial state required
  }

  Future<void> recordReminderSent(String billId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(billingRepositoryProvider).markBillReminded(billId);
      await ref.read(billingProvider.notifier).refresh();
    });
  }
}

final remindersNotifierProvider =
    AsyncNotifierProvider<RemindersNotifier, void>(RemindersNotifier.new);
