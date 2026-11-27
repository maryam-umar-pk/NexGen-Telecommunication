import 'package:flutter/foundation.dart';

@immutable
class BillModel {
  const BillModel({
    required this.id,
    required this.customerId,
    required this.packageId,
    this.billingMonth,
    this.billDate,
    this.dueDate,
    required this.amountPkr,
    required this.status,
    this.paidAt,
    this.paymentMethod,
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.lastRemindedAt,
    this.customerName,
    this.customerPhone,
    this.customerAddressArea,
    this.packageName,
    this.packageSpeedLabel,
  });

  factory BillModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is DateTime) return val;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val);
      }
      return null;
    }

    int parseInt(dynamic val, [int defaultValue = 0]) {
      if (val == null) return defaultValue;
      if (val is int) return val;
      if (val is double) return val.toInt();
      if (val is String) {
        return int.tryParse(val) ?? defaultValue;
      }
      return defaultValue;
    }

    String? cName;
    String? cPhone;
    String? cArea;
    final customerData = json['customers'];
    if (customerData is Map<String, dynamic>) {
      cName = customerData['full_name'] as String? ?? customerData['name'] as String?;
      cPhone = customerData['phone'] as String?;
      cArea = customerData['address_area'] as String? ?? customerData['address'] as String?;
    } else if (customerData is List && customerData.isNotEmpty && customerData.first is Map<String, dynamic>) {
      final map = customerData.first as Map<String, dynamic>;
      cName = map['full_name'] as String? ?? map['name'] as String?;
      cPhone = map['phone'] as String?;
      cArea = map['address_area'] as String? ?? map['address'] as String?;
    }

    String? pName;
    String? pSpeed;
    final packageData = json['packages'];
    if (packageData is Map<String, dynamic>) {
      pName = packageData['name'] as String?;
      pSpeed = packageData['speed_label'] as String?;
    } else if (packageData is List && packageData.isNotEmpty && packageData.first is Map<String, dynamic>) {
      final map = packageData.first as Map<String, dynamic>;
      pName = map['name'] as String?;
      pSpeed = map['speed_label'] as String?;
    }
    pName ??= json['package_name_snapshot'] as String?;

    return BillModel(
      id: json['id'] as String? ?? '',
      customerId: json['customer_id'] as String? ?? json['customerId'] as String? ?? '',
      packageId: json['package_id'] as String? ?? json['packageId'] as String? ?? '',
      billingMonth: parseDate(json['billing_month'] ?? json['billingMonth']),
      billDate: parseDate(json['bill_date'] ?? json['billDate'] ?? json['created_at']),
      dueDate: parseDate(json['due_date'] ?? json['dueDate']),
      amountPkr: parseInt(json['amount_pkr'] ?? json['amountPkr'], 0),
      status: json['status'] as String? ?? 'unpaid',
      paidAt: parseDate(json['paid_at'] ?? json['paidAt']),
      paymentMethod: json['payment_method'] as String? ?? json['paymentMethod'] as String?,
      notes: json['notes'] as String?,
      createdAt: parseDate(json['created_at'] ?? json['createdAt']),
      updatedAt: parseDate(json['updated_at'] ?? json['updatedAt']),
      lastRemindedAt: parseDate(json['last_reminded_at'] ?? json['lastRemindedAt']),
      customerName: cName ?? json['customer_name'] as String?,
      customerPhone: cPhone ?? json['customer_phone'] as String?,
      customerAddressArea: cArea ?? json['customer_address_area'] as String?,
      packageName: pName ?? json['package_name'] as String?,
      packageSpeedLabel: pSpeed ?? json['package_speed_label'] as String?,
    );
  }

  final String id;
  final String customerId;
  final String packageId;
  final DateTime? billingMonth;
  final DateTime? billDate;
  final DateTime? dueDate;
  final int amountPkr;
  final String status;
  final DateTime? paidAt;
  final String? paymentMethod;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastRemindedAt;
  
  // Joined customer / package display fields
  final String? customerName;
  final String? customerPhone;
  final String? customerAddressArea;
  final String? packageName;
  final String? packageSpeedLabel;

  bool get isPaid => status == 'paid';
  bool get isUnpaid => status == 'unpaid';
  bool get isPendingVerification => status == 'pending_verification';
  bool get isOverdue => status == 'overdue';
  bool get wasRemindedToday {
    if (lastRemindedAt == null) return false;
    final now = DateTime.now();
    return lastRemindedAt!.year == now.year &&
        lastRemindedAt!.month == now.month &&
        lastRemindedAt!.day == now.day;
  }

  Map<String, dynamic> toJson() => {
      'id': id,
      'customer_id': customerId,
      'package_id': packageId,
      'billing_month': billingMonth?.toIso8601String().split('T').first,
      'bill_date': billDate?.toIso8601String(),
      'due_date': dueDate?.toIso8601String().split('T').first,
      'amount_pkr': amountPkr,
      'status': status,
      'paid_at': paidAt?.toIso8601String(),
      'payment_method': paymentMethod,
      'notes': notes,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'last_reminded_at': lastRemindedAt?.toIso8601String(),
    };

  BillModel copyWith({
    String? id,
    String? customerId,
    String? packageId,
    DateTime? billingMonth,
    DateTime? billDate,
    DateTime? dueDate,
    int? amountPkr,
    String? status,
    DateTime? paidAt,
    String? paymentMethod,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastRemindedAt,
    String? customerName,
    String? customerPhone,
    String? customerAddressArea,
    String? packageName,
    String? packageSpeedLabel,
  }) => BillModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      packageId: packageId ?? this.packageId,
      billingMonth: billingMonth ?? this.billingMonth,
      billDate: billDate ?? this.billDate,
      dueDate: dueDate ?? this.dueDate,
      amountPkr: amountPkr ?? this.amountPkr,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastRemindedAt: lastRemindedAt ?? this.lastRemindedAt,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerAddressArea: customerAddressArea ?? this.customerAddressArea,
      packageName: packageName ?? this.packageName,
      packageSpeedLabel: packageSpeedLabel ?? this.packageSpeedLabel,
    );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BillModel &&
        other.id == id &&
        other.customerId == customerId &&
        other.packageId == packageId &&
        other.billingMonth == billingMonth &&
        other.billDate == billDate &&
        other.dueDate == dueDate &&
        other.amountPkr == amountPkr &&
        other.status == status &&
        other.paidAt == paidAt &&
        other.paymentMethod == paymentMethod &&
        other.notes == notes &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.lastRemindedAt == lastRemindedAt &&
        other.customerName == customerName &&
        other.customerPhone == customerPhone &&
        other.customerAddressArea == customerAddressArea &&
        other.packageName == packageName &&
        other.packageSpeedLabel == packageSpeedLabel;
  }

  @override
  int get hashCode => Object.hash(
      id,
      customerId,
      packageId,
      billingMonth,
      billDate,
      dueDate,
      amountPkr,
      status,
      paidAt,
      paymentMethod,
      notes,
      createdAt,
      updatedAt,
      lastRemindedAt,
      customerName,
      customerPhone,
      customerAddressArea,
      packageName,
      packageSpeedLabel,
    );
}
