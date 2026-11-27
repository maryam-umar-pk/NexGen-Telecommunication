import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/network/error_mapper.dart';
import '../../../core/network/supabase_client.dart';
import '../domain/bill_model.dart';

@immutable
class PendingPaymentProof {

  const PendingPaymentProof({
    required this.paymentId,
    required this.billId,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddressArea,
    required this.packageName,
    required this.billingMonth,
    required this.amountPkr,
    required this.method,
    this.transactionRef,
    this.screenshotPath,
    required this.submittedAt,
  });
  factory PendingPaymentProof.fromJson(Map<String, dynamic> json) {
    final paymentId = json['id']?.toString() ?? json['payment_id']?.toString() ?? '';
    final billId = json['bill_id']?.toString() ?? '';
    final customerId = json['customer_id']?.toString() ?? '';
    final method = json['method']?.toString() ?? '';
    final transactionRef = json['transaction_ref']?.toString();
    final screenshotPath = json['screenshot_path']?.toString() ?? json['screenshot_url']?.toString();

    final amountDyn = json['amount_pkr'] ?? 0;
    final amountPkr = amountDyn is int ? amountDyn : int.tryParse(amountDyn.toString()) ?? 0;

    DateTime submittedAt;
    final createdAtDyn = json['created_at'];
    if (createdAtDyn != null) {
      submittedAt = DateTime.tryParse(createdAtDyn.toString()) ?? DateTime.now();
    } else {
      submittedAt = DateTime.now();
    }

    var customersMap = <String, dynamic>{};
    final custDyn = json['customers'];
    if (custDyn is Map<String, dynamic>) {
      customersMap = custDyn;
    } else if (custDyn is List && custDyn.isNotEmpty && custDyn.first is Map<String, dynamic>) {
      customersMap = custDyn.first as Map<String, dynamic>;
    }
    final customerName = customersMap['full_name']?.toString() ?? customersMap['name']?.toString() ?? '';
    final customerPhone = customersMap['phone']?.toString() ?? '';
    final customerAddressArea = customersMap['address_area']?.toString() ?? customersMap['address']?.toString() ?? '';

    var billsMap = <String, dynamic>{};
    final billsDyn = json['bills'];
    if (billsDyn is Map<String, dynamic>) {
      billsMap = billsDyn;
    } else if (billsDyn is List && billsDyn.isNotEmpty && billsDyn.first is Map<String, dynamic>) {
      billsMap = billsDyn.first as Map<String, dynamic>;
    }

    DateTime billingMonth;
    final bmDyn = billsMap['billing_month'];
    if (bmDyn != null) {
      billingMonth = DateTime.tryParse(bmDyn.toString()) ?? DateTime(DateTime.now().year, DateTime.now().month, 1);
    } else {
      billingMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
    }

    var packagesMap = <String, dynamic>{};
    final pkgDyn = billsMap['packages'];
    if (pkgDyn is Map<String, dynamic>) {
      packagesMap = pkgDyn;
    } else if (pkgDyn is List && pkgDyn.isNotEmpty && pkgDyn.first is Map<String, dynamic>) {
      packagesMap = pkgDyn.first as Map<String, dynamic>;
    }
    final packageName = packagesMap['name']?.toString() ?? billsMap['package_name_snapshot']?.toString() ?? '';

    return PendingPaymentProof(
      paymentId: paymentId,
      billId: billId,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddressArea: customerAddressArea,
      packageName: packageName,
      billingMonth: billingMonth,
      amountPkr: amountPkr,
      method: method,
      transactionRef: transactionRef,
      screenshotPath: screenshotPath,
      submittedAt: submittedAt,
    );
  }

  final String paymentId;
  final String billId;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String customerAddressArea;
  final String packageName;
  final DateTime billingMonth;
  final int amountPkr;
  final String method;
  final String? transactionRef;
  final String? screenshotPath;
  final DateTime submittedAt;
}

class DigitalReceiptData {

  const DigitalReceiptData({
    required this.receiptNumber,
    required this.billId,
    required this.billingMonth,
    required this.amountPkr,
    required this.method,
    required this.paidAt,
    this.transactionRef,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddressArea,
    required this.packageName,
    required this.packageSpeedLabel,
  });
  factory DigitalReceiptData.fromJson(Map<String, dynamic> json) {
    final receiptNumber = json['receipt_number']?.toString() ??
        json['receiptNumber']?.toString() ??
        '';
    final billId = json['bill_id']?.toString() ?? json['billId']?.toString() ?? '';
    
    final amountDyn = json['amount_pkr'] ?? json['amountPkr'] ?? 0;
    final amountPkr = amountDyn is int
        ? amountDyn
        : int.tryParse(amountDyn.toString()) ?? 0;

    final method = json['method']?.toString() ?? '';
    final transactionRef = json['transaction_ref']?.toString() ??
        json['transactionRef']?.toString();

    DateTime paidAt;
    final paidAtDyn = json['paid_at'] ?? json['paidAt'];
    if (paidAtDyn != null) {
      paidAt = DateTime.tryParse(paidAtDyn.toString()) ?? DateTime.now();
    } else {
      paidAt = DateTime.now();
    }

    var billsMap = <String, dynamic>{};
    final billsDyn = json['bills'];
    if (billsDyn is Map<String, dynamic>) {
      billsMap = billsDyn;
    } else if (billsDyn is List &&
        billsDyn.isNotEmpty &&
        billsDyn.first is Map<String, dynamic>) {
      billsMap = billsDyn.first as Map<String, dynamic>;
    }

    DateTime billingMonth;
    final bmDyn = billsMap['billing_month'] ??
        billsMap['billingMonth'] ??
        json['billing_month'] ??
        json['billingMonth'];
    if (bmDyn != null) {
      billingMonth = DateTime.tryParse(bmDyn.toString()) ??
          DateTime(DateTime.now().year, DateTime.now().month, 1);
    } else {
      billingMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
    }

    var customersMap = <String, dynamic>{};
    final custDyn = json['customers'] ?? billsMap['customers'];
    if (custDyn is Map<String, dynamic>) {
      customersMap = custDyn;
    } else if (custDyn is List &&
        custDyn.isNotEmpty &&
        custDyn.first is Map<String, dynamic>) {
      customersMap = custDyn.first as Map<String, dynamic>;
    }

    final customerName = customersMap['full_name']?.toString() ??
        customersMap['fullName']?.toString() ??
        '';
    final customerPhone = customersMap['phone']?.toString() ?? '';
    final customerAddressArea = customersMap['address_area']?.toString() ??
        customersMap['addressArea']?.toString() ??
        '';

    var packagesMap = <String, dynamic>{};
    final pkgDyn = billsMap['packages'];
    if (pkgDyn is Map<String, dynamic>) {
      packagesMap = pkgDyn;
    } else if (pkgDyn is List &&
        pkgDyn.isNotEmpty &&
        pkgDyn.first is Map<String, dynamic>) {
      packagesMap = pkgDyn.first as Map<String, dynamic>;
    }

    final packageName = packagesMap['name']?.toString() ??
        billsMap['package_name_snapshot']?.toString() ??
        '';
    final packageSpeedLabel = packagesMap['speed_label']?.toString() ??
        packagesMap['speedLabel']?.toString() ??
        '';

    return DigitalReceiptData(
      receiptNumber: receiptNumber,
      billId: billId,
      billingMonth: billingMonth,
      amountPkr: amountPkr,
      method: method,
      paidAt: paidAt,
      transactionRef: transactionRef,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddressArea: customerAddressArea,
      packageName: packageName,
      packageSpeedLabel: packageSpeedLabel,
    );
  }

  final String receiptNumber;
  final String billId;
  final DateTime billingMonth;
  final int amountPkr;
  final String method;
  final DateTime paidAt;
  final String? transactionRef;
  final String customerName;
  final String customerPhone;
  final String customerAddressArea;
  final String packageName;
  final String packageSpeedLabel;
}

class BillingRepository {
  BillingRepository(this._client);

  final SupabaseClient _client;

  Future<List<BillModel>> fetchBillsByMonth(DateTime billingMonth) async {
    try {
      final normalized = DateTime(billingMonth.year, billingMonth.month, 1);
      final monthStr = normalized.toIso8601String().split('T').first;

      final response = await _client
          .from('bills')
          .select('*, customers(full_name, phone, address_area), packages(name, speed_label)')
          .eq('billing_month', monthStr)
          .order('status', ascending: true)
          .order('created_at', ascending: true);

      final list = response as List<dynamic>;
      return list
          .map((e) => BillModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<int> generateMonthlyBills(DateTime billingMonth) async {
    try {
      final normalized = DateTime(billingMonth.year, billingMonth.month, 1);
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

  Future<Map<String, dynamic>> adminMarkBillPaid({
    required String billId,
    required String method,
    String? notes,
  }) async {
    try {
      final response = await _client.rpc(
        'admin_mark_bill_paid',
        params: {
          'p_bill_id': billId,
          'p_method': method,
          'p_notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
        },
      );
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      if (e is FunctionException) {
        final details = e.details;
        if (details is Map && details['error'] != null) {
          final err = details['error'];
          if (err is Map && err['message'] != null) {
            throw err['message'].toString();
          }
          throw err.toString();
        }
        throw Exception(
            e.details?.toString() ?? e.reasonPhrase ?? 'Operation failed');
      }
      if (e is Exception) {
        final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        if (msg.isNotEmpty) {
          throw msg;
        }
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<void> markBillPaidCash({required String billId, String? notes}) async {
    try {
      await _client.rpc(
        'admin_mark_bill_paid',
        params: {
          'p_bill_id': billId,
          'p_method': 'cash',
          if (notes != null && notes.isNotEmpty) 'p_notes': notes,
        },
      );
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      if (e is FunctionException) {
        final details = e.details;
        if (details is Map && details['error'] != null) {
          final err = details['error'];
          if (err is Map && err['message'] != null) {
            throw err['message'].toString();
          }
          throw err.toString();
        }
        throw Exception(
            e.details?.toString() ?? e.reasonPhrase ?? 'Operation failed');
      }
      if (e is Exception) {
        final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        if (msg.isNotEmpty) {
          throw msg;
        }
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<void> markBillReminded(String billId) async {
    try {
      await _client
          .from('bills')
          .update({
            'last_reminded_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', billId);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<List<PendingPaymentProof>> fetchPendingVerifications() async {
    try {
      final response = await _client
          .from('payments')
          .select(
              'id, bill_id, customer_id, method, amount_pkr, transaction_ref, screenshot_path, created_at, customers(full_name, phone, address_area), bills!inner(id, billing_month, amount_pkr, packages(name))')
          .eq('verification_status', 'pending')
          .order('created_at', ascending: true);

      final list = response as List<dynamic>;
      return list
          .map((e) => PendingPaymentProof.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<String> createPaymentScreenshotSignedUrl(String storagePath) async {
    try {
      final signedUrl = await _client.storage
          .from('payment-proofs')
          .createSignedUrl(storagePath, 300);
      return signedUrl;
    } catch (e) {
      if (e is StorageException && e.message.isNotEmpty) {
        throw e.message;
      }
      if (e is Exception) {
        final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        if (msg.isNotEmpty) {
          throw msg;
        }
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<Map<String, dynamic>> adminVerifyPayment({
    required String paymentId,
    required String decision,
    String? rejectionReason,
  }) async {
    try {
      final response = await _client.rpc(
        'admin_verify_payment',
        params: {
          'p_payment_id': paymentId,
          'p_decision': decision,
          'p_rejection_reason': rejectionReason?.trim().isEmpty == true
              ? null
              : rejectionReason?.trim(),
        },
      );
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      if (e is FunctionException) {
        final details = e.details;
        if (details is Map && details['error'] != null) {
          final err = details['error'];
          if (err is Map && err['message'] != null) {
            throw err['message'].toString();
          }
          throw err.toString();
        }
        throw Exception(
            e.details?.toString() ?? e.reasonPhrase ?? 'Operation failed');
      }
      if (e is Exception) {
        final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        if (msg.isNotEmpty) {
          throw msg;
        }
      }
      throw ErrorMapper.map(e);
    }
  }

  Future<DigitalReceiptData> fetchReceiptByBillId(String billId) async {
    try {
      final response = await _client
          .from('payments')
          .select(
              '*, bills!inner(*, customers(full_name, phone, address_area), packages(name, speed_label))')
          .eq('bill_id', billId)
          .eq('verification_status', 'approved')
          .maybeSingle();

      if (response == null) {
        throw Exception('No approved receipt found for bill: $billId');
      }

      return DigitalReceiptData.fromJson(response);
    } catch (e) {
      if (e is PostgrestException && e.message.isNotEmpty) {
        throw e.message;
      }
      if (e is Exception) {
        final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        if (msg.isNotEmpty) {
          throw msg;
        }
      }
      throw ErrorMapper.map(e);
    }
  }
}

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return BillingRepository(client);
});
