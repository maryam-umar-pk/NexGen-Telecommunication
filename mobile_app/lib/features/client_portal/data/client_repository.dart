import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@immutable
class ClientProfileSummary {

  const ClientProfileSummary({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.addressArea,
    required this.connectionStatus,
    required this.packageName,
    required this.packageSpeedLabel,
    required this.packageMonthlyPricePkr,
  });
  factory ClientProfileSummary.fromMap(Map<String, dynamic> map) {
    final pkg = map['packages'] is Map<String, dynamic>
        ? map['packages'] as Map<String, dynamic>
        : <String, dynamic>{};
    return ClientProfileSummary(
      id: map['id']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      addressArea: map['address_area']?.toString() ?? '',
      connectionStatus: map['connection_status']?.toString() ?? 'active',
      packageName: pkg['name']?.toString() ?? 'Standard',
      packageSpeedLabel: pkg['speed_label']?.toString() ?? '',
      packageMonthlyPricePkr:
          int.tryParse(pkg['monthly_price_pkr']?.toString() ?? '0') ?? 0,
    );
  }

  final String id;
  final String fullName;
  final String phone;
  final String addressArea;
  final String connectionStatus; // 'active' / 'suspended'
  final String packageName;
  final String packageSpeedLabel;
  final int packageMonthlyPricePkr;
}

@immutable
class ClientBillItem {

  const ClientBillItem({
    required this.id,
    required this.billingMonth,
    required this.dueDate,
    required this.amountPkr,
    required this.status,
    required this.packageName,
    required this.packageSpeedLabel,
    this.latestRejectionReason,
  });
  factory ClientBillItem.fromMap(Map<String, dynamic> map) {
    String? rejectionReason;
    final payments = map['payments'];
    if (payments is List && payments.isNotEmpty) {
      for (final p in payments) {
        if (p is Map<String, dynamic>) {
          if (p['verification_status'] == 'rejected') {
            rejectionReason = p['rejection_reason']?.toString();
            break;
          }
        }
      }
    }

    return ClientBillItem(
      id: map['id']?.toString() ?? '',
      billingMonth:
          DateTime.tryParse(map['billing_month']?.toString() ?? '') ??
              DateTime.now(),
      dueDate: DateTime.tryParse(map['due_date']?.toString() ?? '') ??
          DateTime.now(),
      amountPkr: int.tryParse(map['amount_pkr']?.toString() ?? '0') ?? 0,
      status: map['status']?.toString() ?? 'unpaid',
      packageName: map['package_name_snapshot']?.toString() ?? 'Internet Package',
      packageSpeedLabel: '',
      latestRejectionReason: rejectionReason,
    );
  }

  final String id;
  final DateTime billingMonth;
  final DateTime dueDate;
  final int amountPkr;
  final String status; // 'unpaid' / 'overdue' / 'pending_verification' / 'paid'
  final String packageName;
  final String packageSpeedLabel;
  final String? latestRejectionReason;
}

@immutable
class SavedPaymentMethodItem {

  const SavedPaymentMethodItem({
    required this.id,
    required this.methodType,
    required this.accountTitle,
    required this.accountNumberMasked,
    required this.isDefault,
  });
  factory SavedPaymentMethodItem.fromMap(Map<String, dynamic> map) => SavedPaymentMethodItem(
      id: map['id']?.toString() ?? '',
      methodType: (map['provider'] ?? map['method_type'])?.toString() ??
          'jazzcash',
      accountTitle: map['account_title']?.toString() ?? '',
      accountNumberMasked:
          (map['masked_label'] ?? map['account_number_masked'])?.toString() ??
              '',
      isDefault: map['is_default'] == true,
    );

  final String id;
  final String methodType; // 'jazzcash' / 'easypaisa' / 'bank_transfer' / 'card'
  final String accountTitle;
  final String accountNumberMasked;
  final bool isDefault;
}

@immutable
class ClientPortalData {
  const ClientPortalData({
    required this.profile,
    required this.bills,
    required this.savedPaymentMethods,
  });

  final ClientProfileSummary profile;
  final List<ClientBillItem> bills;
  final List<SavedPaymentMethodItem> savedPaymentMethods;
}

class ClientRepository {
  ClientRepository([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<ClientPortalData> fetchPortalData() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    // 1. Fetch customer profile joined with package
    final customerRes = await _client
        .from('customers')
        .select(
            'id, full_name, phone, address_area, connection_status, packages(id, name, speed_label, monthly_price_pkr)')
        .eq('auth_user_id', userId)
        .isFilter('deleted_at', null)
        .limit(1)
        .maybeSingle();

    if (customerRes == null) {
      throw Exception('Customer profile not found for user');
    }

    final profile = ClientProfileSummary.fromMap(customerRes);
    final customerId = customerRes['id'].toString();

    // 2. Fetch bills with nested payments
    final billsRes = await _client
        .from('bills')
        .select(
            'id, billing_month, due_date, package_name_snapshot, amount_pkr, status, payments(id, receipt_number, method, submission_type, verification_status, rejection_reason, paid_at, created_at)')
        .eq('customer_id', customerId)
        .order('billing_month', ascending: false);

    final bills = (billsRes as List<dynamic>)
        .map((b) => ClientBillItem.fromMap(b as Map<String, dynamic>))
        .toList();

    // 3. Fetch saved payment methods
    final paymentMethodsRes = await _client
        .from('saved_payment_methods')
        .select('id, provider, account_title, masked_label, is_default, created_at')
        .eq('customer_id', customerId)
        .isFilter('deleted_at', null)
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);

    final savedPaymentMethods = (paymentMethodsRes as List<dynamic>)
        .map((m) => SavedPaymentMethodItem.fromMap(m as Map<String, dynamic>))
        .toList();

    return ClientPortalData(
      profile: profile,
      bills: bills,
      savedPaymentMethods: savedPaymentMethods,
    );
  }

  Future<Map<String, dynamic>> submitSimulatedCheckout({
    required String billId,
    required String method,
    String? transactionRef,
  }) async {
    final res = await _client.rpc(
      'client_simulated_checkout',
      params: {
        'p_bill_id': billId,
        'p_method': method,
        'p_transaction_ref': transactionRef,
      },
    );
    return res is Map<String, dynamic>
        ? res
        : Map<String, dynamic>.from(res as Map);
  }

  Future<String> uploadPaymentProofImage({
    required File file,
    required String customerId,
    required String billId,
  }) async {
    final storagePath = '$customerId/${billId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _client.storage.from('payment-proofs').upload(
          storagePath,
          file,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    return storagePath;
  }

  Future<Map<String, dynamic>> submitPaymentProof({
    required String billId,
    required String method,
    required String screenshotUrl,
    String? transactionRef,
  }) async {
    final res = await _client.rpc(
      'client_submit_payment_proof',
      params: {
        'p_bill_id': billId,
        'p_method': method,
        'p_screenshot_url': screenshotUrl,
        'p_transaction_ref': transactionRef,
      },
    );
    return res is Map<String, dynamic>
        ? res
        : Map<String, dynamic>.from(res as Map);
  }

  Future<void> addSavedPaymentMethod({
    required String customerId,
    required String methodType,
    required String accountTitle,
    required String accountNumberMasked,
    bool? isDefault,
  }) async {
    final existing = await _client
        .from('saved_payment_methods')
        .select('id')
        .eq('customer_id', customerId)
        .isFilter('deleted_at', null);
    final savedMethodsEmpty = (existing as List).isEmpty;
    await _client.from('saved_payment_methods').insert({
      'customer_id': customerId,
      'provider': methodType,
      'account_title': accountTitle,
      'masked_label': accountNumberMasked,
      'is_default': savedMethodsEmpty,
    });
  }

  Future<void> updateSavedPaymentMethod({
    required String id,
    required String methodType,
    required String accountTitle,
    required String accountNumberMasked,
  }) async {
    await _client.from('saved_payment_methods').update({
      'provider': methodType,
      'account_title': accountTitle,
      'masked_label': accountNumberMasked,
    }).eq('id', id);
  }

  Future<void> deleteSavedPaymentMethod(String id) async {
    await _client
        .from('saved_payment_methods')
        .update({'deleted_at': DateTime.now().toIso8601String()})
        .eq('id', id);
  }
}

final clientRepositoryProvider = Provider<ClientRepository>((ref) => ClientRepository());
