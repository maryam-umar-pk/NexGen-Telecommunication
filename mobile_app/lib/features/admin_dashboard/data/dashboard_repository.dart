import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/network/error_mapper.dart';
import '../../../core/network/supabase_client.dart';

@immutable
class DashboardKpis {
  const DashboardKpis({
    required this.activeCustomers,
    required this.suspendedCustomers,
    required this.collectedPkr,
    required this.pendingPkr,
    required this.pendingVerificationsCount,
    required this.dueForDisconnectionCount,
  });

  factory DashboardKpis.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is double) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    return DashboardKpis(
      activeCustomers: parseInt(json['active_customers'] ?? json['activeCustomers']),
      suspendedCustomers: parseInt(json['suspended_customers'] ?? json['suspendedCustomers']),
      collectedPkr: parseInt(json['collected_pkr'] ?? json['collectedPkr']),
      pendingPkr: parseInt(json['pending_pkr'] ?? json['pendingPkr']),
      pendingVerificationsCount: parseInt(json['pending_verifications_count'] ?? json['pendingVerificationsCount']),
      dueForDisconnectionCount: parseInt(json['due_for_disconnection_count'] ?? json['dueForDisconnectionCount']),
    );
  }

  final int activeCustomers;
  final int suspendedCustomers;
  final int collectedPkr;
  final int pendingPkr;
  final int pendingVerificationsCount;
  final int dueForDisconnectionCount;

  Map<String, dynamic> toJson() => {
      'active_customers': activeCustomers,
      'suspended_customers': suspendedCustomers,
      'collected_pkr': collectedPkr,
      'pending_pkr': pendingPkr,
      'pending_verifications_count': pendingVerificationsCount,
      'due_for_disconnection_count': dueForDisconnectionCount,
    };

  DashboardKpis copyWith({
    int? activeCustomers,
    int? suspendedCustomers,
    int? collectedPkr,
    int? pendingPkr,
    int? pendingVerificationsCount,
    int? dueForDisconnectionCount,
  }) => DashboardKpis(
      activeCustomers: activeCustomers ?? this.activeCustomers,
      suspendedCustomers: suspendedCustomers ?? this.suspendedCustomers,
      collectedPkr: collectedPkr ?? this.collectedPkr,
      pendingPkr: pendingPkr ?? this.pendingPkr,
      pendingVerificationsCount: pendingVerificationsCount ?? this.pendingVerificationsCount,
      dueForDisconnectionCount: dueForDisconnectionCount ?? this.dueForDisconnectionCount,
    );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DashboardKpis &&
        other.activeCustomers == activeCustomers &&
        other.suspendedCustomers == suspendedCustomers &&
        other.collectedPkr == collectedPkr &&
        other.pendingPkr == pendingPkr &&
        other.pendingVerificationsCount == pendingVerificationsCount &&
        other.dueForDisconnectionCount == dueForDisconnectionCount;
  }

  @override
  int get hashCode => Object.hash(
      activeCustomers,
      suspendedCustomers,
      collectedPkr,
      pendingPkr,
      pendingVerificationsCount,
      dueForDisconnectionCount,
    );
}

class DashboardRepository {
  DashboardRepository(this._client);

  final SupabaseClient _client;

  Future<DashboardKpis> fetchDashboardKpis(DateTime month) async {
    try {
      final normalized = DateTime(month.year, month.month, 1);
      final monthStr = normalized.toIso8601String().split('T').first;

      final customersResponse = await _client
          .from('customers')
          .select('connection_status')
          .isFilter('deleted_at', null);

      var activeCustomers = 0;
      var suspendedCustomers = 0;

      for (final c in customersResponse) {
        final status = c['connection_status'] as String?;
        if (status == 'active') {
          activeCustomers++;
        } else if (status == 'suspended') {
          suspendedCustomers++;
        }
      }

      final billsResponse = await _client
          .from('bills')
          .select('amount_pkr, status')
          .eq('billing_month', monthStr);

      var collectedPkr = 0;
      var pendingPkr = 0;
      var pendingVerificationsCount = 0;
      var dueForDisconnectionCount = 0;

      for (final b in billsResponse) {
        final status = b['status'] as String? ?? '';
        final amount = b['amount_pkr'];
        var amountInt = 0;
        if (amount is int) {
          amountInt = amount;
        } else if (amount is double) {
          amountInt = amount.toInt();
        } else if (amount is String) {
          amountInt = int.tryParse(amount) ?? 0;
        }

        if (status == 'paid') {
          collectedPkr += amountInt;
        } else if (status == 'unpaid' || status == 'pending_verification' || status == 'overdue') {
          pendingPkr += amountInt;
        }

        if (status == 'pending_verification') {
          pendingVerificationsCount++;
        } else if (status == 'overdue') {
          dueForDisconnectionCount++;
        }
      }

      return DashboardKpis(
        activeCustomers: activeCustomers,
        suspendedCustomers: suspendedCustomers,
        collectedPkr: collectedPkr,
        pendingPkr: pendingPkr,
        pendingVerificationsCount: pendingVerificationsCount,
        dueForDisconnectionCount: dueForDisconnectionCount,
      );
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<int> generateMissingBills(DateTime month) async {
    try {
      final normalized = DateTime(month.year, month.month, 1);
      final monthStr = normalized.toIso8601String().split('T').first;

      final response = await _client.rpc(
        'generate_monthly_bills',
        params: {'p_billing_month': monthStr},
      );
      if (response is Map && response['generated_count'] != null) {
        return int.tryParse(response['generated_count'].toString()) ?? 0;
      }
      if (response is int) return response;
      return 0;
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return DashboardRepository(client);
});
